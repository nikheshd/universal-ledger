package com.vidha

class QuickLogWidgetProvider : ActionShortcutWidgetProvider() {
    override val actionUri: String get() = "vidha://quick_log"
    override val iconRes: Int get() = R.drawable.ic_widget_add
    override val labelText: String get() = "Quick Log"
    override val requestCodeBase: Int get() = 9100
}
