// SPDX-License-Identifier: GPL-3.0-or-later
// Test aid, built with HAMMEMO_BUILD_TESTS only: opens every page in two window sizes and two
// themes, saves a picture of each and fails on any QML warning.
#pragma once

class QGuiApplication;
class QQmlApplicationEngine;
class QString;

int runTour(QGuiApplication &app, QQmlApplicationEngine &engine, const QString &folder);
