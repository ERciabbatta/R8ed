import 'package:flutter/material.dart';
import 'package:r8ed/pages/login.dart';
import 'package:r8ed/pages/client/register_client.dart';
import 'package:r8ed/pages/employer/register_employer.dart';
import 'package:r8ed/pages/worker/register_worker.dart';
import 'package:r8ed/pages/worker/home_worker.dart';
import 'package:r8ed/pages/worker/profile_worker.dart';
import 'package:r8ed/pages/worker/settings_worker.dart';
import 'package:r8ed/pages/worker/messages_worker.dart';

class AppRouter {
  static final Map<String, WidgetFunction> routes = {
    '/login': (context) => const Login(),
    '/register_client': (context) => const RegisterClient(),
    '/register_employer': (context) => const RegisterEmployer(),
    '/register_worker': (context) => const RegisterWorker(),
    '/home_worker': (context) => const HomeWorker(),
    '/profile_worker': (context) => const ProfileWorker(),
    '/settings_worker': (context) => const SettingsWorker(),
    '/messages_worker': (context) => const MessagesWorker(),
  };
}

typedef WidgetFunction = Widget Function(BuildContext context);
