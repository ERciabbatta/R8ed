import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/pages/employer/employer_ui.dart';

const kChip = Color(0xFFE3E6EE);
const kGreenSoft = Color(0xFFD8F0E2);

Widget profileStars(double rating, double size) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: List.generate(5, (i) {
      final value = rating - i;
      final icon = value >= 0.75
          ? Icons.star_rounded
          : value >= 0.25
          ? Icons.star_half_rounded
          : Icons.star_outline_rounded;
      return Icon(icon, color: kGold, size: size);
    }),
  );
}

BoxDecoration profileTileDecoration() {
  return BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(14),
    border: Border.all(color: kBorder, width: 1.2),
  );
}

class ProfileCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;

  const ProfileCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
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
      child: child,
    );
  }
}

class ProfileSectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onActionTap;
  final Widget? trailing;

  const ProfileSectionHeader({
    super.key,
    required this.title,
    this.action,
    this.onActionTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: GoogleFonts.montserrat(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: kNavy,
            ),
          ),
        ),
        if (action != null)
          GestureDetector(
            onTap: onActionTap,
            behavior: HitTestBehavior.opaque,
            child: Text(
              action!,
              style: GoogleFonts.montserrat(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: kGoldDark,
              ),
            ),
          ),
        if (trailing != null) ...[
          const SizedBox(width: 10),
          trailing!,
        ],
      ],
    );
  }
}

class ProfileOutlinedButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  const ProfileOutlinedButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, color: kNavy, size: 22),
        label: Text(
          label,
          style: GoogleFonts.montserrat(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: kNavy,
          ),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          side: const BorderSide(color: kNavy, width: 1.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
      ),
    );
  }
}

class ReviewTile extends StatelessWidget {
  final Map<String, dynamic> review;
  const ReviewTile({super.key, required this.review});

  @override
  Widget build(BuildContext context) {
    final rating = (review['rating'] as num?)?.toDouble() ?? 0;
    final date = formatDate(review['date']);
    final by = [review['author'], review['place'], date]
        .where((e) => e != null && e.toString().isNotEmpty)
        .join(' · ');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: profileTileDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          profileStars(rating, 20),
          const SizedBox(height: 8),
          Text(
            '“${review['text'] ?? ''}”',
            style: GoogleFonts.montserrat(
              fontSize: 15,
              fontStyle: FontStyle.italic,
              height: 1.4,
              color: kNavy,
            ),
          ),
          if (by.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              by,
              style: GoogleFonts.montserrat(fontSize: 13, color: kGrey),
            ),
          ],
        ],
      ),
    );
  }
}

class ProfileLayout extends StatelessWidget {
  final String title;
  final String name;
  final String? subtitle;
  final String city;
  final bool showRating;
  final double? rating;
  final int reviewsCount;
  final List<String> tags;
  final List<Widget> sections;

  /// Widget mostrati a destra nella top bar (es. tasto Segnala).
  final List<Widget>? actions;
  final Future<void> Function() onRefresh;

  const ProfileLayout({
    super.key,
    required this.title,
    required this.name,
    this.subtitle,
    this.city = '',
    this.showRating = true,
    this.rating,
    this.reviewsCount = 0,
    this.tags = const [],
    this.sections = const [],
    this.actions,
    required this.onRefresh,
  });

  Widget _topBar(BuildContext context) {
    final hasActions = actions != null && actions!.isNotEmpty;
    return Container(
      width: double.infinity,
      color: kNavy,
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            IconButton(
              onPressed: () => Navigator.maybePop(context),
              icon: const Icon(
                Icons.chevron_left_rounded,
                color: Colors.white,
                size: 32,
              ),
            ),
            Expanded(
              child: Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.montserrat(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
            if (hasActions)
              Row(mainAxisSize: MainAxisSize.min, children: actions!)
            else
              const SizedBox(width: 48),
          ],
        ),
      ),
    );
  }

  Widget _avatar() {
    return SizedBox(
      width: 76,
      height: 76,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          initialsAvatar(name, 76),
          Positioned(
            right: -4,
            bottom: -4,
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: kGold,
                shape: BoxShape.circle,
                border: Border.all(color: kNavy, width: 2),
              ),
              child: const Icon(Icons.verified_rounded,
                  color: kNavy, size: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _identityCard() {
    return ProfileCard(
      child: Column(
        children: [
          Row(
            children: [
              _avatar(),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? 'Il tuo profilo' : name,
                      style: GoogleFonts.montserrat(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: kNavy,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: GoogleFonts.montserrat(
                          fontSize: 15,
                          color: kNavy,
                        ),
                      ),
                    ],
                    if (city.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined,
                              color: kNavy, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            city,
                            style: GoogleFonts.montserrat(
                              fontSize: 14,
                              color: kNavy,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (showRating) ...[
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  rating == null ? '–' : rating!.toStringAsFixed(1),
                  style: GoogleFonts.montserrat(
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                    color: kNavy,
                    height: 1.1,
                  ),
                ),
                const SizedBox(width: 10),
                profileStars(rating ?? 0, 28),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              reviewsCount == 0
                  ? 'Ancora nessuna recensione'
                  : 'Basata su $reviewsCount recensioni',
              style: GoogleFonts.montserrat(fontSize: 14, color: kGrey),
            ),
          ],
          if (tags.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: tags
                  .map(
                    (tag) => Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: kChip,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    tag,
                    style: GoogleFonts.montserrat(
                      fontSize: 14,
                      color: kNavy,
                    ),
                  ),
                ),
              )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final spaced = <Widget>[];
    for (final s in sections) {
      spaced.add(const SizedBox(height: 18));
      spaced.add(s);
    }
    return Scaffold(
      backgroundColor: kBg,
      body: RefreshIndicator(
        color: kGold,
        onRefresh: onRefresh,
        child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          children: [
            _topBar(context),
            Stack(
              children: [
                const Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 130,
                  child: ColoredBox(color: kNavy),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    0,
                    16,
                    MediaQuery.paddingOf(context).bottom + 100,
                  ),
                  child: Column(
                    children: [
                      _identityCard(),
                      ...spaced,
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      ),
    );
  }
}
