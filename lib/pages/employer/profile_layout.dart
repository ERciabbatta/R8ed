import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/pages/employer/employer_ui.dart';

const kChip = Color(0xFFF0F1F5);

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

class ProfileCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;

  const ProfileCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F0B1A3A),
            blurRadius: 20,
            offset: Offset(0, 6),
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

  const ProfileSectionHeader({
    super.key,
    required this.title,
    this.action,
    this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: GoogleFonts.montserrat(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: kNavy,
            ),
          ),
        ),
        if (action != null)
          GestureDetector(
            onTap: onActionTap,
            child: Text(
              action!,
              style: GoogleFonts.montserrat(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: kGrey,
              ),
            ),
          ),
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
      height: 52,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, color: kNavy, size: 22),
        label: Text(
          label,
          style: GoogleFonts.montserrat(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: kNavy,
          ),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          side: const BorderSide(color: kNavy, width: 1.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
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
    final by = [review['author'], review['place']]
        .where((e) => e != null && e.toString().isNotEmpty)
        .join(' · ');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          profileStars(rating, 20),
          const SizedBox(height: 8),
          Text(
            '“${review['text'] ?? ''}”',
            style: GoogleFonts.montserrat(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              height: 1.4,
              color: kNavy,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  by,
                  style: GoogleFonts.montserrat(fontSize: 11, color: kGrey),
                ),
              ),
              Text(
                formatDate(review['date']),
                style: GoogleFonts.montserrat(fontSize: 11, color: kGrey),
              ),
            ],
          ),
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

  /// Widget mostrati a destra, sulla stessa riga del titolo (es. tasto Segnala).
  final List<Widget>? actions;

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
  });

  Widget _topBar(BuildContext context) {
    final hasActions = actions != null && actions!.isNotEmpty;
    return Container(
      width: double.infinity,
      color: kNavy,
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 36),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 48,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 100),
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.montserrat(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.chevron_left_rounded,
                      color: Colors.white, size: 30),
                ),
              ),
              if (hasActions)
                Align(
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: actions!,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _avatar() {
    return SizedBox(
      width: 84,
      height: 84,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          initialsAvatar(name, 84),
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: kGold,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: const Icon(Icons.verified_rounded,
                  color: Colors.white, size: 15),
            ),
          ),
        ],
      ),
    );
  }

  Widget _identityCard() {
    return Transform.translate(
      offset: const Offset(0, -20),
      child: ProfileCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _avatar(),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name.isEmpty ? 'Il tuo profilo' : name,
                        style: GoogleFonts.montserrat(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: kNavy,
                        ),
                      ),
                      if (subtitle != null && subtitle!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          subtitle!,
                          style: GoogleFonts.montserrat(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: kNavy,
                          ),
                        ),
                      ],
                      if (city.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(Icons.location_on_outlined,
                                color: kGrey, size: 14),
                            const SizedBox(width: 4),
                            Text(
                              city,
                              style: GoogleFonts.montserrat(
                                  fontSize: 12, color: kGrey),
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
              const SizedBox(height: 16),
              Row(
                children: [
                  Text(
                    rating == null ? '–' : rating!.toStringAsFixed(1),
                    style: GoogleFonts.montserrat(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: kNavy,
                      height: 1,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      profileStars(rating ?? 0, 22),
                      const SizedBox(height: 2),
                      Text(
                        reviewsCount == 0
                            ? 'Ancora nessuna recensione'
                            : 'Basata su $reviewsCount recensioni',
                        style:
                        GoogleFonts.montserrat(fontSize: 10, color: kGrey),
                      ),
                    ],
                  ),
                ],
              ),
            ],
            if (tags.isNotEmpty) ...[
              const SizedBox(height: 14),
              SizedBox(
                height: 32,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: tags
                      .map(
                        (tag) => Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: kChip,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        tag,
                        style: GoogleFonts.montserrat(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: kNavy,
                        ),
                      ),
                    ),
                  )
                      .toList(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final spaced = <Widget>[];
    for (var i = 0; i < sections.length; i++) {
      spaced.add(sections[i]);
      if (i < sections.length - 1) spaced.add(const SizedBox(height: 14));
    }
    return Scaffold(
      backgroundColor: kBg,
      body: SingleChildScrollView(
        child: Column(
          children: [
            _topBar(context),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Column(
                children: [
                  _identityCard(),
                  Transform.translate(
                    offset: const Offset(0, -6),
                    child: Column(children: spaced),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}