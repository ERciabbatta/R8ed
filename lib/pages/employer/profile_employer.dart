import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/pages/employer/employer_ui.dart';
import 'package:r8ed/pages/employer/profile_company_employer.dart';
import 'package:r8ed/pages/employer/profile_person_employer.dart';
import 'package:r8ed/pages/employer/settings_employer.dart';
import 'package:r8ed/widgets/logout_widget.dart';
import 'package:liquid_glass_ios_widgets/liquid_glass_ios_widgets.dart';

class ProfileEmployer extends StatefulWidget {
  const ProfileEmployer({super.key});

  @override
  State<ProfileEmployer> createState() => _ProfileEmployerState();
}

class _ProfileEmployerState extends State<ProfileEmployer> {
  late final String _uid = FirebaseAuth.instance.currentUser?.uid ?? '';
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _userS =
  FirebaseFirestore.instance.collection('users').doc(_uid).snapshots();
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _empS =
  FirebaseFirestore.instance.collection('employers').doc(_uid).snapshots();

  Future<void> _refresh() async {
    final db = FirebaseFirestore.instance;
    await Future.wait([
      db.collection('users').doc(_uid)
          .get(const GetOptions(source: Source.server)),
      db.collection('employers').doc(_uid)
          .get(const GetOptions(source: Source.server)),
    ]);
  }

  Widget _choice({
    required String title,
    required String subtitle,
    required Widget visual,
    required Widget page,
  }) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => page),
      ),
      child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: kBorder, width: 1.2),
            boxShadow: const [
              BoxShadow(
                color: Color(0x140B1A3A),
                blurRadius: 16,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              visual,
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: GoogleFonts.montserrat(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: kNavy,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.montserrat(fontSize: 13.5, color: kGrey),
              ),
              const SizedBox(height: 12),
              const Icon(Icons.chevron_right_rounded, color: kNavy, size: 30),
            ],
          ),
      ),
    );
  }

  Widget _iconCircle(IconData icon) {
    return Container(
      width: 88,
      height: 88,
      decoration: const BoxDecoration(color: kIconBg, shape: BoxShape.circle),
      child: Icon(icon, color: kGold, size: 44),
    );
  }

  Widget _settingsButton() {
    if (Theme.of(context).platform == TargetPlatform.iOS) {
      return LiquidGlassButton.icon(
        systemImage: 'gearshape',
        style: LiquidGlassButtonStyle.glass,
        foregroundColor: Colors.white,
        iconSize: 28,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const SettingsEmployer(),
            ),
          );
        },
      );
    } else {
      return IconButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const SettingsEmployer(),
            ),
          );
        },
        icon: const Icon(
          Icons.settings_outlined,
          color: Colors.white,
          size: 28,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageShell(
      title: 'Profilo',
      subtitle: 'Quale profilo vuoi aprire?',
      actions: [_settingsButton()],
      child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _userS,
        builder: (context, userSnap) {
          final user = userSnap.data?.data() ?? <String, dynamic>{};
          return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: _empS,
            builder: (context, empSnap) {
              final emp = empSnap.data?.data() ?? <String, dynamic>{};
              final person =
              '${firstText(user, ['first_name'])} ${firstText(user, ['last_name'])}'
                  .trim();
              final company = firstText(
                  emp, ['company_name', 'business_name', 'company', 'name']);

              return Column(
                children: [
                  // Area scrollabile: soltanto le due card
                  Expanded(
                    child: RefreshIndicator(
                      color: kGold,
                      onRefresh: _refresh,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          const spacing = 14.0;
                          ((constraints.maxHeight - spacing) / 2)
                              .clamp(220.0, 300.0);

                          return Column(
                            children: [
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                                  child: Column(
                                    children: [
                                      Expanded(
                                        child: _choice(
                                          title: 'Profilo azienda',
                                          subtitle: company,
                                          visual: _iconCircle(Icons.business_rounded),
                                          page: const ProfileCompanyEmployer(),
                                        ),
                                      ),

                                      const SizedBox(height: 14),

                                      Expanded(
                                        child: _choice(
                                          title: 'Profilo personale',
                                          subtitle: person.isEmpty
                                              ? 'I tuoi dati personali'
                                              : person,
                                          visual: initialsAvatar(person, 88),
                                          page: const ProfilePersonEmployer(),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              const Padding(
                                padding: EdgeInsets.only(top: 4, bottom: 8),
                                child: LogoutWidget(),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ],
              );

            },
          );
        },
      ),
    );
  }
}
