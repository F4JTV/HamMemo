# SPDX-License-Identifier: GPL-3.0-or-later
# Makes the Android package folder: the manifest template of the installed Qt, with the package
# name, the label and the icon of HamMemo, plus the resources. Starting from the template of that
# Qt version avoids a manifest that goes stale with the next one.
#
# cmake -DTEMPLATE=<Qt>/src/android/templates/AndroidManifest.xml -DRES=<res> -DOUTPUT=<folder> -P make_package.cmake
foreach(name TEMPLATE RES OUTPUT)
    if(NOT DEFINED ${name})
        message(FATAL_ERROR "make_package.cmake: -D${name}=... is missing")
    endif()
endforeach()
if(NOT EXISTS "${TEMPLATE}")
    message(FATAL_ERROR "The manifest template of Qt for Android was not found: ${TEMPLATE}")
endif()

file(READ "${TEMPLATE}" manifest)
string(REPLACE "package=\"org.qtproject.example\"" "package=\"org.hammemo.app\"" manifest "${manifest}")
string(REPLACE "-- %%INSERT_APP_NAME%% --" "HamMemo" manifest "${manifest}")
string(REPLACE "-- %%INSERT_APP_ICON%% --" "@mipmap/ic_launcher" manifest "${manifest}")
if(NOT manifest MATCHES "android:icon=")        # templates before Qt 6.9
    string(REPLACE "<application" "<application\n        android:icon=\"@mipmap/ic_launcher\"" manifest "${manifest}")
endif()

foreach(expected "org.hammemo.app" "android:icon=\"@mipmap/ic_launcher\"" "android:label=\"HamMemo\""
                 "%%INSERT_APP_LIB_NAME%%")
    string(FIND "${manifest}" "${expected}" position)
    if(position EQUAL -1)
        message(FATAL_ERROR "The manifest template of this Qt version has changed: \"${expected}\" "
                            "is missing from the result. See packaging/android/make_package.cmake.")
    endif()
endforeach()

file(REMOVE_RECURSE "${OUTPUT}")
file(MAKE_DIRECTORY "${OUTPUT}")
file(WRITE "${OUTPUT}/AndroidManifest.xml" "${manifest}")
file(COPY "${RES}" DESTINATION "${OUTPUT}")
