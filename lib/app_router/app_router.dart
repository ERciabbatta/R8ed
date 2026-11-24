import 'package:flutter/material.dart';
import 'package:r8ed/pages/login.dart';
import 'package:r8ed/pages/client/register_client.dart';
import 'package:r8ed/pages/employer/activity.dart';
import 'package:r8ed/pages/employer/candidates.dart';
import 'package:r8ed/pages/employer/create_jobs.dart';
import 'package:r8ed/pages/employer/jobs_employer.dart';
import 'package:r8ed/pages/employer/engagements.dart';
import 'package:r8ed/pages/employer/home_employer.dart';
import 'package:r8ed/pages/employer/messages_employer.dart';
import 'package:r8ed/pages/employer/profile_company_employer.dart';
import 'package:r8ed/pages/employer/profile_employer.dart';
import 'package:r8ed/pages/employer/register_employer.dart';
import 'package:r8ed/pages/employer/settings_employer.dart';
import 'package:r8ed/pages/worker/create_service_card.dart';
import 'package:r8ed/pages/worker/home_worker.dart';
import 'package:r8ed/pages/worker/jobs_worker.dart';
import 'package:r8ed/pages/worker/messages_worker.dart';
import 'package:r8ed/pages/worker/my_service_cards.dart';
import 'package:r8ed/pages/worker/notifications_worker.dart';
import 'package:r8ed/pages/worker/profile_worker.dart';
import 'package:r8ed/pages/worker/register_worker.dart';
import 'package:r8ed/pages/worker/settings_worker.dart';
import 'package:r8ed/pages/welcome.dart';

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
    '/employer/activity': (context) => const ActivityEmployer(),
    '/employer/candidates': (context) => const CandidatesEmployer(),
    '/employer/create_jobs': (context) => const CreateJobEmployer(),
    '/employer/employer_jobs': (context) => const JobsEmployer(),
    '/employer/engagements': (context) => const EngagementsEmployer(),
    '/employer/home': (context) => const HomeEmployer(),
    '/employer/messages': (context) => const MessagesEmployer(),
    '/employer/profile_company': (context) => const ProfileCompanyEmployer(),
    '/employer/profile': (context) => const ProfileEmployer(),
    '/employer/register': (context) => const RegisterEmployer(),
    '/employer/settings': (context) => const SettingsEmployer(),
    '/worker/create_service_card': (context) => const CreateServiceCard(),
    '/worker/jobs': (context) => const JobsWorker(),
    '/worker/my_service_cards': (context) => const MyServiceCards(),
    '/worker/notifications': (context) => const NotificationsWorker(),
    '/welcome': (context) => const Welcome(),
  };
}

typedef WidgetFunction = Widget Function(BuildContext context);