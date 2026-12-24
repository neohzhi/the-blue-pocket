import 'package:material_ui/material_ui.dart';

import 'package:the_blue_pocket/features/hub/shortcuts/portal_url_policy.dart';

class PortalLink {
  /// Stable, lowercase identifier (`[a-z0-9_]`). It is stored by the launcher
  /// inside pinned Home Screen shortcuts, so never rename or reuse one.
  final String id;
  final String titleKey;
  final String subtitleKey;
  final String url;
  final IconData icon;

  /// Hidden in the Student Hub until the user switches it on in Customize Hub
  /// Links. Use it for portals that only some students need.
  final bool defaultHidden;

  const PortalLink({
    required this.id,
    required this.titleKey,
    required this.subtitleKey,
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

const List<PortalLink> kAcademicLinks = [
  PortalLink(
    id: 'urlearn',
    titleKey: 'hub_link_urlearn_title',
    subtitleKey: 'hub_link_urlearn_subtitle',
    url: 'https://urlearn.unimap.edu.my/',
    icon: Icons.laptop_chromebook,
  ),
  PortalLink(
    id: 'osi',
    titleKey: 'hub_link_osi_title',
    subtitleKey: 'hub_link_osi_subtitle',
    url: 'https://osi.unimap.edu.my/OSI_V2/login.jsp',
    icon: Icons.badge_outlined,
  ),
  PortalLink(
    id: 'course_reg',
    titleKey: 'hub_link_course_reg_title',
    subtitleKey: 'hub_link_course_reg_subtitle',
    url: 'https://courseregdeg.unimap.edu.my/SPODEG/',
    icon: Icons.how_to_reg_outlined,
  ),
  PortalLink(
    id: 'course_prereg',
    titleKey: 'hub_link_course_prereg_title',
    subtitleKey: 'hub_link_course_prereg_subtitle',
    url: 'https://coursepreregdeg.unimap.edu.my/SPOPREDEG/SPO_login.jsp',
    icon: Icons.edit_note_rounded,
  ),
  PortalLink(
    id: 'website',
    titleKey: 'hub_link_website_title',
    subtitleKey: 'hub_link_website_subtitle',
    url: 'https://www.unimap.edu.my/index.php/en/',
    icon: Icons.language,
  ),
  PortalLink(
    id: 'calendar',
    titleKey: 'hub_link_calendar_title',
    subtitleKey: 'hub_link_calendar_subtitle',
    url: 'https://www.unimap.edu.my/index.php/en/campus-life/reference/academic-calendar',
    icon: Icons.calendar_month,
  ),
  PortalLink(
    id: 'complaint',
    titleKey: 'hub_link_complaint_title',
    subtitleKey: 'hub_link_complaint_subtitle',
    url: 'https://www.unimap.edu.my/index.php/en/customer-complaints-feedback-system',
    icon: Icons.feedback_rounded,
  ),
  PortalLink(
    id: 'library',
    titleKey: 'hub_link_library_title',
    subtitleKey: 'hub_link_library_subtitle',
    url: 'https://localcat.unimap.edu.my/',
    icon: Icons.menu_book_rounded,
  ),
  PortalLink(
    id: 'eaduan',
    titleKey: 'hub_link_eaduan_title',
    subtitleKey: 'hub_link_eaduan_subtitle',
    url: 'https://homes.unimap.edu.my/HOMES_V1/logoutAduan.jsp',
    icon: Icons.home_repair_service_outlined,
    defaultHidden: true,
  ),
  PortalLink(
    id: 'urpay',
    titleKey: 'hub_link_urpay_title',
    subtitleKey: 'hub_link_urpay_subtitle',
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
    titleKey: 'hub_link_national_title',
    subtitleKey: 'hub_link_national_subtitle',
    url: 'tel:999',
    icon: Icons.sos,
  ),
  PortalLink(
    id: 'security',
    titleKey: 'hub_link_security_title',
    subtitleKey: 'hub_link_security_subtitle',
    url: 'tel:049414417',
    icon: Icons.local_police_outlined,
  ),
  PortalLink(
    id: 'health',
    titleKey: 'hub_link_health_title',
    subtitleKey: 'hub_link_health_subtitle',
    url: 'tel:01120957068',
    icon: Icons.local_hospital_outlined,
  ),
  PortalLink(
    id: 'htf',
    titleKey: 'hub_link_htf_title',
    subtitleKey: 'hub_link_htf_subtitle',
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
