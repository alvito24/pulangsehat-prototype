import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Data model for a connected family member shown on the Sync Status screen.
class FamilyMember {
  final String name;
  final String relation;
  final String status;
  final String bpm;
  final String? avatarUrl;

  const FamilyMember({
    required this.name,
    required this.relation,
    this.status = 'Synced',
    this.bpm = '84 Bpm',
    this.avatarUrl,
  });
}

/// Card widget that displays a connected family member / caregiver.
///
/// Shows avatar, name, relationship label, sync status badge, and heart‑rate.
class FamilyMemberCard extends StatelessWidget {
  final FamilyMember member;

  const FamilyMemberCard({super.key, required this.member});

  // ── Palette ──
  static const _primary = Color(0xFF7E0B48);
  static const _nameColor = Color(0xFF0F172A);
  static const _subtitleColor = Color(0xFF64748B);
  static const _badgeBg = Color(0xFFFCE7F3);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // ── Avatar ──
          _buildAvatar(),
          const SizedBox(width: 12),

          // ── Name & relation ──
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.name,
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: _nameColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  member.relation,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: _subtitleColor,
                  ),
                ),
              ],
            ),
          ),

          // ── Status badge + BPM ──
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _buildStatusBadge(),
              const SizedBox(height: 4),
              Text(
                member.bpm,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  color: _subtitleColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar() {
    if (member.avatarUrl != null && member.avatarUrl!.isNotEmpty) {
      return CircleAvatar(
        radius: 24,
        backgroundImage: NetworkImage(member.avatarUrl!),
        backgroundColor: _primary.withOpacity(0.1),
      );
    }

    return CircleAvatar(
      radius: 24,
      backgroundColor: _primary.withOpacity(0.1),
      child: Text(
        member.name.isNotEmpty ? member.name[0].toUpperCase() : '?',
        style: GoogleFonts.plusJakartaSans(
          color: _primary,
          fontWeight: FontWeight.w700,
          fontSize: 18,
        ),
      ),
    );
  }

  Widget _buildStatusBadge() {
    final Color bg;
    final Color textColor;

    switch (member.status.toLowerCase()) {
      case 'synced':
        bg = _badgeBg;
        textColor = _primary;
        break;
      case 'pending':
        bg = const Color(0xFFFFF3E0);
        textColor = const Color(0xFFF57C00);
        break;
      default:
        bg = const Color(0xFFEEEEEE);
        textColor = const Color(0xFF757575);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Text(
        member.status,
        style: GoogleFonts.plusJakartaSans(
          color: textColor,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
