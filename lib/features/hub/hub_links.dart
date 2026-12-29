import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/features/hub/shortcuts/portal_url_policy.dart';
import 'package:the_blue_pocket/l10n/l10n.dart';

class PortalLink {
  /// Stable, lowercase identifier (`[a-z0-9_]`). It is stored by the launcher
  /// inside pinned Home Screen shortcuts, so never rename or reuse one.
  final String id;
  final L10nText title;
  final L10nText subtitle;
  final String url;
  final IconData icon;

  /// Hidden in the Student Hub until the user switches it on in Customize Hub
  /// Links. Use it for portals that only some students need.
  final bool defaultHidden;

  const PortalLink({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.url,
    required this.icon,
    this.defaultHidden = false,
  });
}

enum SocialGlyph { instagram }

class SocialLink {
  final String name;
  final String url;
  final IconData? icon;
  final SocialGlyph? customGlyph;
  final Color brandColor;
  final Color? iconColor;

  Color get displayIconColor => iconColor ?? brandColor;

  const SocialLink({
    required this.name,
    required this.url,
    required this.brandColor,
    this.icon,
    this.customGlyph,
    this.iconColor,
  });
}

abstract final class _PortalCopy {
  static String urlearnTitle(AppLocalizations l) => l.hub_link_urlearn_title;
  static String urlearnSubtitle(AppLocalizations l) =>
      l.hub_link_urlearn_subtitle;
  static String osiTitle(AppLocalizations l) => l.hub_link_osi_title;
  static String osiSubtitle(AppLocalizations l) => l.hub_link_osi_subtitle;
  static String courseRegTitle(AppLocalizations l) =>
      l.hub_link_course_reg_title;
  static String courseRegSubtitle(AppLocalizations l) =>
      l.hub_link_course_reg_subtitle;
  static String coursePreregTitle(AppLocalizations l) =>
      l.hub_link_course_prereg_title;
  static String coursePreregSubtitle(AppLocalizations l) =>
      l.hub_link_course_prereg_subtitle;
  static String websiteTitle(AppLocalizations l) => l.hub_link_website_title;
  static String websiteSubtitle(AppLocalizations l) =>
      l.hub_link_website_subtitle;
  static String calendarTitle(AppLocalizations l) => l.hub_link_calendar_title;
  static String calendarSubtitle(AppLocalizations l) =>
      l.hub_link_calendar_subtitle;
  static String complaintTitle(AppLocalizations l) =>
      l.hub_link_complaint_title;
  static String complaintSubtitle(AppLocalizations l) =>
      l.hub_link_complaint_subtitle;
  static String libraryTitle(AppLocalizations l) => l.hub_link_library_title;
  static String librarySubtitle(AppLocalizations l) =>
      l.hub_link_library_subtitle;
  static String eaduanTitle(AppLocalizations l) => l.hub_link_eaduan_title;
  static String eaduanSubtitle(AppLocalizations l) =>
      l.hub_link_eaduan_subtitle;
  static String urpayTitle(AppLocalizations l) => l.hub_link_urpay_title;
  static String urpaySubtitle(AppLocalizations l) => l.hub_link_urpay_subtitle;
  static String nationalTitle(AppLocalizations l) => l.hub_link_national_title;
  static String nationalSubtitle(AppLocalizations l) =>
      l.hub_link_national_subtitle;
  static String securityTitle(AppLocalizations l) => l.hub_link_security_title;
  static String securitySubtitle(AppLocalizations l) =>
      l.hub_link_security_subtitle;
  static String healthTitle(AppLocalizations l) => l.hub_link_health_title;
  static String healthSubtitle(AppLocalizations l) =>
      l.hub_link_health_subtitle;
  static String htfTitle(AppLocalizations l) => l.hub_link_htf_title;
  static String htfSubtitle(AppLocalizations l) => l.hub_link_htf_subtitle;
}

const List<PortalLink> kAcademicLinks = [
  PortalLink(
    id: 'urlearn',
    title: _PortalCopy.urlearnTitle,
    subtitle: _PortalCopy.urlearnSubtitle,
    url: 'https://urlearn.unimap.edu.my/',
    icon: Icons.laptop_chromebook,
  ),
  PortalLink(
    id: 'osi',
    title: _PortalCopy.osiTitle,
    subtitle: _PortalCopy.osiSubtitle,
    url: 'https://osi.unimap.edu.my/OSI_V2/login.jsp',
    icon: Icons.badge_outlined,
  ),
  PortalLink(
    id: 'course_reg',
    title: _PortalCopy.courseRegTitle,
    subtitle: _PortalCopy.courseRegSubtitle,
    url: 'https://courseregdeg.unimap.edu.my/SPODEG/',
    icon: Icons.how_to_reg_outlined,
  ),
  PortalLink(
    id: 'course_prereg',
    title: _PortalCopy.coursePreregTitle,
    subtitle: _PortalCopy.coursePreregSubtitle,
    url: 'https://coursepreregdeg.unimap.edu.my/SPOPREDEG/SPO_login.jsp',
    icon: Icons.edit_note_rounded,
  ),
  PortalLink(
    id: 'website',
    title: _PortalCopy.websiteTitle,
    subtitle: _PortalCopy.websiteSubtitle,
    url: 'https://www.unimap.edu.my/index.php/en/',
    icon: Icons.language,
  ),
  PortalLink(
    id: 'calendar',
    title: _PortalCopy.calendarTitle,
    subtitle: _PortalCopy.calendarSubtitle,
    url: 'https://www.unimap.edu.my/index.php/en/campus-life/reference/academic-calendar',
    icon: Icons.calendar_month,
  ),
  PortalLink(
    id: 'complaint',
    title: _PortalCopy.complaintTitle,
    subtitle: _PortalCopy.complaintSubtitle,
    url: 'https://www.unimap.edu.my/index.php/en/customer-complaints-feedback-system',
    icon: Icons.feedback_rounded,
  ),
  PortalLink(
    id: 'library',
    title: _PortalCopy.libraryTitle,
    subtitle: _PortalCopy.librarySubtitle,
    url: 'https://localcat.unimap.edu.my/',
    icon: Icons.menu_book_rounded,
  ),
  PortalLink(
    id: 'eaduan',
    title: _PortalCopy.eaduanTitle,
    subtitle: _PortalCopy.eaduanSubtitle,
    url: 'https://homes.unimap.edu.my/HOMES_V1/logoutAduan.jsp',
    icon: Icons.home_repair_service_outlined,
    defaultHidden: true,
  ),
  PortalLink(
    id: 'urpay',
    title: _PortalCopy.urpayTitle,
    subtitle: _PortalCopy.urpaySubtitle,
    url: 'https://urpay.unimap.edu.my/fpx/auth-login',
    icon: Icons.payments_outlined,
    defaultHidden: true,
  ),
];

/// Academic links that can be pinned to the Home Screen: the ones whose URL passes
/// [isPinnablePortalUrl]. `tel:` and social links are never pinnable.
final List<PortalLink> kPinnablePortalLinks = List.unmodifiable(
  kAcademicLinks.where((l) => isPinnablePortalUrl(l.url)),
);

const List<PortalLink> kEmergencyLinks = [
  PortalLink(
    id: 'national',
    title: _PortalCopy.nationalTitle,
    subtitle: _PortalCopy.nationalSubtitle,
    url: 'tel:999',
    icon: Icons.sos,
  ),
  PortalLink(
    id: 'security',
    title: _PortalCopy.securityTitle,
    subtitle: _PortalCopy.securitySubtitle,
    url: 'tel:049414417',
    icon: Icons.local_police_outlined,
  ),
  PortalLink(
    id: 'health',
    title: _PortalCopy.healthTitle,
    subtitle: _PortalCopy.healthSubtitle,
    url: 'tel:01120957068',
    icon: Icons.local_hospital_outlined,
  ),
  PortalLink(
    id: 'htf',
    title: _PortalCopy.htfTitle,
    subtitle: _PortalCopy.htfSubtitle,
    url: 'tel:049767333',
    icon: Icons.medical_services_outlined,
  ),
];

const List<SocialLink> kSocialLinks = [
  SocialLink(
    name: 'Facebook',
    url: 'https://www.facebook.com/UniversitiMalaysiaPerlis/',
    icon: Icons.facebook,
    brandColor: Color(0xFF1877F2),
  ),
  SocialLink(
    name: 'Instagram',
    url: 'https://www.instagram.com/universitimalaysiaperlis/?hl=en',
    customGlyph: SocialGlyph.instagram,
    brandColor: Color(0xFFE4405F),
  ),
  SocialLink(
    name: 'TikTok',
    url: 'https://www.tiktok.com/@universitimalaysiaperlis',
    icon: Icons.tiktok_rounded,
    brandColor: Color(0xFF00F2FE),
    iconColor: Color(0xFF00838F),
  ),
];
