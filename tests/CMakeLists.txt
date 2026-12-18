find_package(Qt6 6.4 REQUIRED COMPONENTS Test)

list(TRANSFORM HAMMEMO_CORE PREPEND "${PROJECT_SOURCE_DIR}/" OUTPUT_VARIABLE HAMMEMO_CORE_FILES)
qt_add_executable(tst_hammemo
    tst_hammemo.cpp
    ${HAMMEMO_CORE_FILES}
    ${PROJECT_SOURCE_DIR}/src/app/Database.cpp
    ${PROJECT_SOURCE_DIR}/src/app/Database.h
    ${PROJECT_SOURCE_DIR}/src/app/SearchEngine.cpp
    ${PROJECT_SOURCE_DIR}/src/app/SearchEngine.h
    ${PROJECT_SOURCE_DIR}/src/app/UserStore.cpp
    ${PROJECT_SOURCE_DIR}/src/app/UserStore.h
)
target_include_directories(tst_hammemo PRIVATE ${PROJECT_SOURCE_DIR}/src/core ${PROJECT_SOURCE_DIR}/src/app)
target_link_libraries(tst_hammemo PRIVATE Qt6::Core Qt6::Qml Qt6::Test)
qt_add_resources(tst_hammemo test_data PREFIX "/" BASE ${PROJECT_SOURCE_DIR}
    FILES ${PROJECT_SOURCE_DIR}/data/bandplans.json ${PROJECT_SOURCE_DIR}/data/bands.json ${PROJECT_SOURCE_DIR}/data/cables.json
        ${PROJECT_SOURCE_DIR}/data/cty.csv ${PROJECT_SOURCE_DIR}/data/dxcc_fr.json ${PROJECT_SOURCE_DIR}/data/pages.json
        ${PROJECT_SOURCE_DIR}/data/sheets.json ${PROJECT_SOURCE_DIR}/data/spots.json ${PROJECT_SOURCE_DIR}/data/tones.json
        ${PROJECT_SOURCE_DIR}/data/toroids.json
)
add_test(NAME calculations_and_data COMMAND tst_hammemo)

add_test(NAME interface_tour COMMAND hammemo)
set_tests_properties(interface_tour PROPERTIES
    ENVIRONMENT "HAMMEMO_TOUR=${CMAKE_BINARY_DIR}/tour;HAMMEMO_DATA_DIR=${CMAKE_BINARY_DIR}/tour-data"
    TIMEOUT 600
)
