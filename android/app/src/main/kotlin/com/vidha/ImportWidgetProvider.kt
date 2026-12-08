package com.vidha

class ImportWidgetProvider : ActionShortcutWidgetProvider() {
    override val actionUri: String get() = "vidha://import"
    override val iconRes: Int get() = R.drawable.ic_widget_import
    override val labelText: String get() = "Import"
    override val requestCodeBase: Int get() = 9200
}
