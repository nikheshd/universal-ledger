import * as admin from "firebase-admin";
import { onRequest, HttpsOptions } from "firebase-functions/v2/https";
import { defineSecret } from "firebase-functions/params";
import type { Request, Response } from "express";

admin.initializeApp();

/**
 * Web OAuth Client ID matching `google-services.json` (client_type: 3)
 * and `GoogleAuthService.serverClientId` in the Flutter client.
 */
const GOOGLE_OAUTH_CLIENT_ID =
  "392990192143-sm1jn93dcf5ul4t2hutqs66ptb4la69l.apps.googleusercontent.com";

const GOOGLE_TOKEN_ENDPOINT = "https://oauth2.googleapis.com/token";

/**
 * Stored securely in Google Cloud Secret Manager via:
 * `firebase functions:secrets:set GOOGLE_OAUTH_CLIENT_SECRET`
 */
const googleClientSecret = defineSecret("GOOGLE_OAUTH_CLIENT_SECRET");

const functionConfig: HttpsOptions = {
  region: "us-central1",
  secrets: [googleClientSecret],
  cors: false,
  maxInstances: 10,
};

interface GoogleTokenResponse {
  access_token?: string;
  refresh_token?: string;
  expires_in?: number;
  scope?: string;
  token_type?: string;
  error?: string;
  error_description?: string;
}

/**
 * Verifies the caller's Firebase Auth ID token from `Authorization: Bearer <token>`.
 */
async function verifyFirebaseUser(req: Request, res: Response): Promise<admin.auth.DecodedIdToken | null> {
  const authHeader = req.headers.authorization;
  if (!authHeader || !authHeader.startsWith("Bearer ")) {
    res.status(401).json({
      error: "unauthenticated",
      message: "Missing Authorization Bearer Firebase ID token.",
    });
    return null;
  }

  const idToken = authHeader.slice("Bearer ".length).trim();
  if (!idToken) {
    res.status(401).json({
      error: "unauthenticated",
      message: "Empty Firebase ID token.",
    });
    return null;
  }

  try {
    return await admin.auth().verifyIdToken(idToken);
  } catch (err) {
    console.warn("Firebase ID token verification failed:", err);
    res.status(401).json({
      error: "invalid_firebase_token",
      message: "Firebase ID token is invalid or expired.",
    });
    return null;
  }
}

/**
 * Exchanges a one-time `serverAuthCode` from `google_sign_in` (`authorizeServer`)
 * for a short-lived `accessToken` and long-lived `refreshToken`.
 */
export const exchangeDriveAuthCode = onRequest(functionConfig, async (req, res) => {
  if (req.method !== "POST") {
    res.status(405).json({ error: "method_not_allowed", message: "Use POST." });
    return;
  }

  const decodedUser = await verifyFirebaseUser(req, res);
  if (!decodedUser) return;

  const serverAuthCode =
    typeof req.body?.serverAuthCode === "string" ? req.body.serverAuthCode.trim() : "";

  if (!serverAuthCode) {
    res.status(400).json({
      error: "invalid_request",
      message: "serverAuthCode is required.",
    });
    return;
  }

  try {
    const body = new URLSearchParams({
      code: serverAuthCode,
      client_id: GOOGLE_OAUTH_CLIENT_ID,
      client_secret: googleClientSecret.value().trim(),
      grant_type: "authorization_code",
    });

    const tokenRes = await fetch(GOOGLE_TOKEN_ENDPOINT, {
      method: "POST",
      headers: { "Content-Type": "application/x-www-form-urlencoded" },
      body: body.toString(),
    });

    const payload = (await tokenRes.json()) as GoogleTokenResponse;

    if (!tokenRes.ok || !payload.access_token) {
      console.error("Google auth code exchange failed:", {
        uid: decodedUser.uid,
        status: tokenRes.status,
        error: payload.error,
      });
      res.status(tokenRes.status === 400 ? 400 : 502).json({
        error: payload.error ?? "token_exchange_failed",
        message: payload.error_description ?? "Failed to exchange Google serverAuthCode.",
      });
      return;
    }

    res.status(200).json({
      accessToken: payload.access_token,
      refreshToken: payload.refresh_token ?? null,
      expiresIn: payload.expires_in ?? 3600,
      scope: payload.scope ?? "",
      tokenType: payload.token_type ?? "Bearer",
    });
  } catch (err) {
    console.error("Unexpected error in exchangeDriveAuthCode:", err);
    res.status(500).json({
      error: "internal_error",
      message: "Unexpected error exchanging Google authorization code.",
    });
  }
});

/**
 * Uses a stored Google OAuth `refreshToken` to mint a fresh 1-hour Drive `accessToken`
 * without requiring an interactive Android Activity or Google Sign-In popup.
 */
export const refreshDriveAccessToken = onRequest(functionConfig, async (req, res) => {
  if (req.method !== "POST") {
    res.status(405).json({ error: "method_not_allowed", message: "Use POST." });
    return;
  }

  const decodedUser = await verifyFirebaseUser(req, res);
  if (!decodedUser) return;

  const refreshToken =
    typeof req.body?.refreshToken === "string" ? req.body.refreshToken.trim() : "";

  if (!refreshToken) {
    res.status(400).json({
      error: "invalid_request",
      message: "refreshToken is required.",
    });
    return;
  }

  try {
    const body = new URLSearchParams({
      client_id: GOOGLE_OAUTH_CLIENT_ID,
      client_secret: googleClientSecret.value().trim(),
      refresh_token: refreshToken,
      grant_type: "refresh_token",
    });

    const tokenRes = await fetch(GOOGLE_TOKEN_ENDPOINT, {
      method: "POST",
      headers: { "Content-Type": "application/x-www-form-urlencoded" },
      body: body.toString(),
    });

    const payload = (await tokenRes.json()) as GoogleTokenResponse;

    if (!tokenRes.ok || !payload.access_token) {
      const isRevoked = payload.error === "invalid_grant";
      console.warn("Google token refresh failed:", {
        uid: decodedUser.uid,
        status: tokenRes.status,
        error: payload.error,
      });
      res.status(isRevoked ? 401 : 502).json({
        error: payload.error ?? "token_refresh_failed",
        message:
          payload.error_description ??
          (isRevoked
            ? "Google refresh token was revoked or expired. Re-authentication required."
            : "Failed to refresh Google Drive access token."),
      });
      return;
    }

    res.status(200).json({
      accessToken: payload.access_token,
      expiresIn: payload.expires_in ?? 3600,
      scope: payload.scope ?? "",
      tokenType: payload.token_type ?? "Bearer",
    });
  } catch (err) {
    console.error("Unexpected error in refreshDriveAccessToken:", err);
    res.status(500).json({
      error: "internal_error",
      message: "Unexpected error refreshing Google Drive access token.",
    });
  }
});
