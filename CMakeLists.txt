cmake_minimum_required(VERSION 3.21)

project(HamMemo
    VERSION 1.0.0
    DESCRIPTION "Amateur radio memo, converters and calculators"
    LANGUAGES CXX
)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
    set(CMAKE_BUILD_TYPE Release)
endif()

option(HAMMEMO_BUILD_TESTS "Build the unit tests and the interface tour" OFF)

# Qt 6.4 is the version of Ubuntu 24.04 and Debian 12.
find_package(Qt6 6.4 REQUIRED COMPONENTS Core Gui Qml Quick QuickControls2)
# The position of the device on the coordinates page; the button is hidden without the module.
find_package(Qt6 6.4 QUIET COMPONENTS Positioning)
qt_standard_project_setup()
# Qt 6.6 and later: the Android paths below are plain JSON-safe strings, so the new behaviour fits.
if(QT_KNOWN_POLICY_QTP0002)
    qt_policy(SET QTP0002 NEW)
endif()

set(HAMMEMO_QML
    ActionButton.qml
    AntennaSketch.qml
    AppView.qml
    AttenuatorPage.qml
    BandPage.qml
    BandRow.qml
    BandStrip.qml
    BandsSection.qml
    BeaconsPage.qml
    Card.qml
    Chips.qml
    CoaxLossPage.qml
    CoaxTablePage.qml
    CoilPage.qml
    ColorCodePage.qml
    CoordinatesPage.qml
    DbGainPage.qml
    DbRatioPage.qml
    DividerPage.qml
    DxccPage.qml
    FavoriteButton.qml
    Fields.qml
    GroupCard.qml
    GroupingsPage.qml
    Icon.qml
    IconButton.qml
    InputBox.qml
    LineLengthPage.qml
    LinkBudgetPage.qml
    LinkSection.qml
    ListRow.qml
    LocatorPage.qml
    Main.qml
    MineSection.qml
    NavBar.qml
    NavItem.qml
    NavRail.qml
    NoisePage.qml
    NoteEditor.qml
    Notice.qml
    NumField.qml
    OhmPage.qml
    PageScroll.qml
    PagesSection.qml
    Picker.qml
    PlanRow.qml
    PowerPage.qml
    RcPage.qml
    ReactancePage.qml
    ResonancePage.qml
    ResultRow.qml
    RlcPage.qml
    SafetyPage.qml
    SearchPage.qml
    SectionBase.qml
    SettingsPage.qml
    SheetPage.qml
    SheetRow.qml
    SinePage.qml
    SmeterPage.qml
    SplitSection.qml
    SpotsPage.qml
    StageRow.qml
    SwrPage.qml
    Theme.qml
    Toast.qml
    TonesPage.qml
    TopBar.qml
    ToroidPage.qml
    TransformerPage.qml
    Txt.qml
    Units.qml
    UnitsPage.qml
    UtcClock.qml
    WavelengthPage.qml
    WireAntennaPage.qml
    WirePage.qml
    YagiPage.qml
    ZonePicker.qml
)
list(TRANSFORM HAMMEMO_QML PREPEND qml/)
foreach(file IN LISTS HAMMEMO_QML)
    get_filename_component(name ${file} NAME)
    set_source_files_properties(${file} PROPERTIES QT_RESOURCE_ALIAS ${name})
endforeach()
set_source_files_properties(qml/Theme.qml qml/Units.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

set(HAMMEMO_DATA
    data/bandplans.json
    data/bands.json
    data/cables.json
    data/cty.csv
    data/dxcc_fr.json
    data/pages.json
    data/sheets.json
    data/spots.json
    data/tones.json
    data/toroids.json
)
set(HAMMEMO_CORE
    src/core/CallsignLookup.cpp
    src/core/CallsignLookup.h
    src/core/Coordinates.cpp
    src/core/Coordinates.h
    src/core/Format.cpp
    src/core/Format.h
    src/core/NtfGrid.cpp
    src/core/NtfGrid.h
    src/core/RadioMath.cpp
    src/core/RadioMath.h
)

qt_add_executable(hammemo WIN32
    src/app/main.cpp
    ${HAMMEMO_CORE}
)

# The scan only serves static Qt builds and Android; with the Qt of a Linux distribution it
# just prints warnings about plugins that are not packaged.
set(HAMMEMO_SCAN "")
if(UNIX AND NOT ANDROID AND NOT APPLE)
    set(HAMMEMO_SCAN NO_IMPORT_SCAN)
endif()
qt_add_qml_module(hammemo
    URI HamMemo
    VERSION 1.0
    ${HAMMEMO_SCAN}
    RESOURCE_PREFIX /qt/qml     # the default from Qt 6.5 (policy QTP0001), spelled out for Qt 6.4
    QML_FILES ${HAMMEMO_QML}
    SOURCES
        src/app/Calc.cpp
        src/app/Calc.h
        src/app/Database.cpp
        src/app/Database.h
        src/app/Gps.cpp
        src/app/Gps.h
        src/app/Platform.cpp
        src/app/Platform.h
        src/app/SearchEngine.cpp
        src/app/SearchEngine.h
        src/app/Shell.h
        src/app/UserStore.cpp
        src/app/UserStore.h
)

qt_add_resources(hammemo hammemo_data PREFIX "/" FILES ${HAMMEMO_DATA})
qt_add_resources(hammemo hammemo_fonts
    PREFIX "/fonts"
    BASE assets/fonts
    FILES
        assets/fonts/B612-Regular.ttf
        assets/fonts/Barlow-Regular.ttf
        assets/fonts/Barlow-SemiBold.ttf
)
qt_add_resources(hammemo hammemo_icons
    PREFIX "/icons"
    BASE assets/icons
    FILES assets/icons/hammemo.png
)

target_include_directories(hammemo PRIVATE src/core src/app)
target_compile_definitions(hammemo PRIVATE HAMMEMO_VERSION="${PROJECT_VERSION}")
target_link_libraries(hammemo PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Qml
    Qt6::Quick
    Qt6::QuickControls2
)
if(Qt6Positioning_FOUND)
    target_link_libraries(hammemo PRIVATE Qt6::Positioning)
    target_compile_definitions(hammemo PRIVATE HAMMEMO_POSITIONING)
else()
    message(STATUS "Qt Positioning not found: no position of the device on the coordinates page")
endif()
if(MSVC)
    target_compile_options(hammemo PRIVATE /utf-8 /W3)
else()
    target_compile_options(hammemo PRIVATE -Wall -Wextra)
endif()

if(WIN32)
    set(HAMMEMO_RC "${CMAKE_CURRENT_BINARY_DIR}/hammemo.rc")
    configure_file(packaging/windows/hammemo.rc.in "${HAMMEMO_RC}" @ONLY)
    target_sources(hammemo PRIVATE "${HAMMEMO_RC}")
endif()

if(ANDROID)
    set(HAMMEMO_ANDROID_PACKAGE "${CMAKE_CURRENT_BINARY_DIR}/android-package")
    get_filename_component(HAMMEMO_QT_ANDROID "${Qt6_DIR}/../../.." ABSOLUTE)
    execute_process(
        COMMAND ${CMAKE_COMMAND}
            "-DTEMPLATE=${HAMMEMO_QT_ANDROID}/src/android/templates/AndroidManifest.xml"
            "-DRES=${CMAKE_CURRENT_SOURCE_DIR}/packaging/android/res"
            "-DOUTPUT=${HAMMEMO_ANDROID_PACKAGE}"
            -P "${CMAKE_CURRENT_SOURCE_DIR}/packaging/android/make_package.cmake"
        RESULT_VARIABLE HAMMEMO_PACKAGE_RESULT
    )
    if(NOT HAMMEMO_PACKAGE_RESULT EQUAL 0)
        message(FATAL_ERROR "The Android package folder could not be made.")
    endif()
    # 1.2.3 gives 10203: Android only accepts an update with a higher number.
    math(EXPR HAMMEMO_VERSION_CODE
        "${PROJECT_VERSION_MAJOR} * 10000 + ${PROJECT_VERSION_MINOR} * 100 + ${PROJECT_VERSION_PATCH}")
    set_target_properties(hammemo PROPERTIES
        QT_ANDROID_PACKAGE_SOURCE_DIR "${HAMMEMO_ANDROID_PACKAGE}"
        QT_ANDROID_PACKAGE_NAME "org.hammemo.app"
        QT_ANDROID_VERSION_NAME "${PROJECT_VERSION}"
        QT_ANDROID_VERSION_CODE "${HAMMEMO_VERSION_CODE}"
        QT_ANDROID_MIN_SDK_VERSION 28
    )
    if(Qt6Positioning_FOUND AND COMMAND qt_add_android_permission)
        qt_add_android_permission(hammemo NAME android.permission.ACCESS_COARSE_LOCATION)
        qt_add_android_permission(hammemo NAME android.permission.ACCESS_FINE_LOCATION)
    endif()
endif()

if(UNIX AND NOT ANDROID AND NOT APPLE)
    include(GNUInstallDirs)
    install(TARGETS hammemo RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
    install(FILES packaging/linux/org.hammemo.app.desktop
        DESTINATION ${CMAKE_INSTALL_DATADIR}/applications
        RENAME hammemo.desktop
    )
    install(FILES packaging/linux/hammemo.metainfo.xml
        DESTINATION ${CMAKE_INSTALL_DATADIR}/metainfo
    )
    foreach(size 48 128 256)
        install(FILES assets/icons/hammemo-${size}.png
            DESTINATION ${CMAKE_INSTALL_DATADIR}/icons/hicolor/${size}x${size}/apps
            RENAME hammemo.png
        )
    endforeach()
elseif(NOT ANDROID)
    # On Android the program is a library that androiddeployqt puts in the APK: nothing to install.
    install(TARGETS hammemo RUNTIME DESTINATION . BUNDLE DESTINATION .)
endif()

if(HAMMEMO_BUILD_TESTS)
    enable_testing()
    target_sources(hammemo PRIVATE src/app/Tour.cpp src/app/Tour.h)
    target_compile_definitions(hammemo PRIVATE HAMMEMO_TOUR)
    add_subdirectory(tests)
endif()
