import QtCore

// ~/.config/kde-matugen-colors/config.conf, which the KDE Matugen Colors service reads
Settings {
    location: StandardPaths.writableLocation(StandardPaths.ConfigLocation) + "/kde-matugen-colors/config.conf"
    category: "CUSTOM"

    property int monitor: 0
    property string color
    property string color_last: "#d0265c"
    property string custom_colors_list
    property string custom_colors_list_last
    property bool light: false
    property int ncolor: 0
    property bool pywal: false
    property bool pywal_light: false
    property real light_saturation_multiplier: 1.0
    property real dark_saturation_multiplier: 1.0
    property real light_brightness_multiplier: 1.0
    property real dark_brightness_multiplier: 1.0
    property bool plasma_follows_scheme: true
    property bool pywal_follows_scheme: true
    property bool disable_konsole: false
    property string iconslight
    property string iconsdark
    property string plasma_style_light
    property string plasma_style_dark
    property int konsole_opacity: 100
    property int konsole_opacity_dark: 100
    property bool konsole_blur: false
    property int titlebar_opacity: 100
    property int titlebar_opacity_dark: 100
    property int toolbar_opacity: 100
    property int toolbar_opacity_dark: 100
    property bool sierra_breeze_buttons_color: false
    property bool klassy_windeco_outline: false
    property bool titlebar_opacity_override: false
    property string darker_window_list
    property string on_change_hook
    property string gui_custom_exec_location
    property bool use_startup_delay: false
    property int startup_delay: 0
    property int main_loop_delay: 1
    property int screenshot_delay: 900
    property bool once_after_change: false
    property bool pause_mode: false
    property bool manual_fetch: false
    property bool fetch_colors: false
    property bool screenshot_only_mode: false
    property int scheme_variant: 5
    property real chroma_multiplier: 1.0
    property real tone_multiplier: 1.0
    property real frame_contrast: 0.2
    property real contrast_level: 0.0
    property string spec_version: "2025"
    property bool kde_rounded_corners_effect_outline: false
}
