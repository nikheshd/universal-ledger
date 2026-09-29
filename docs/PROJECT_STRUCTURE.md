# Flutter Project Structure: Universal Ledger

A Flutter project might look overwhelming at first because it contains files for many different operating systems. However, as a Flutter developer, **you will spend 99% of your time in just two places: the `lib/` folder and `pubspec.yaml`.**

## The Core Files (Where you do your work)

* **`lib/`**: This is the heart of your application. All of the Dart code you write goes in here.
  * **`lib/main.dart`**: This is the entry point of your app. When the app launches, this is the very first file that runs.
  * **`lib/database/`**: Contains the local database configuration.
    * `database.dart`: The custom schema rules you write.
    * `database.g.dart`: The generated SQL mapping code (never edit this manually).
  * **`lib/blocs/`**: Contains the `flutter_bloc` state management code that separates business logic from UI.
    * `templates/`: Manages the library of templates.
    * `logs/`: Manages the chronological history of ledger entries.
  * **`lib/screens/`**: Contains the UI layout and visual components.
    * `main_navigation_screen.dart`: The global bottom navigation shell.
    * `templates/`: Contains the templates library and creation screens.
    * `logs/`: Contains the chronological ledger screens.
* **`pubspec.yaml`**: This is the configuration file for your project. You use this to add external packages (like `drift` for your database or `uuid` for generating IDs), manage your app's version number, and declare assets like custom fonts or images.
* **`AGENTS.md`**: This is a custom file specific to your project containing the architectural guidelines and boundaries for this ledger app (e.g., reminding us not to use Riverpod and to stick to `flutter_bloc`).

## The Supporting Folders (The platforms and tools)

* **`android/`, `windows/`, `macos/`, `ios/`, `linux/`, `web/`**: These folders contain the platform-specific boilerplate code required to turn your Dart code into actual apps for their respective platforms. You rarely need to touch these unless you are changing app icons, modifying permissions, or adding custom native SDKs.
* **`test/`**: This is where you write automated tests to verify your Dart code works correctly. 
* **`.dart_tool/` & `build/`**: These are hidden/temporary folders where Flutter stores generated files (like our `database.g.dart` build cache) and the final compiled applications. You can completely ignore these; they are automatically managed by the system.
* **`.gitignore`**: A standard file that tells Git (version control) which files and folders to ignore when saving your code (like the `build/` folder).
