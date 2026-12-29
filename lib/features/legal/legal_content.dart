import 'package:the_blue_pocket/core/config/app_constants.dart';
import 'package:the_blue_pocket/features/legal/legal_model.dart';

/// The Terms of Service and Privacy Policy, written once. The in-app viewer
/// renders these directly, and `tool/generate_legal_docs.py` turns the same
/// file into the hosted HTML and Markdown copies in `docs/legal/`.
///
/// Keep this file in the plain shape the generator reads: adjacent single-quoted
/// strings, `$kAppName` and `$kSupportEmail` as the only interpolations,
/// `**bold**` for emphasis and a leading "• " for bullets.
///
/// Whenever the text changes in a way that matters to the person accepting it,
/// raise [kLegalVersion] (which re-asks for consent) and update
/// [kLegalLastUpdatedDate]. Run the generator afterwards.

/// Integer version of the two documents. [kTermsVersion] in the consent
/// provider follows it.
const int kLegalVersion = 1;

final DateTime kLegalLastUpdatedDate = DateTime(2026, 12, 10);

const LegalDocument kPrivacyPolicy = LegalDocument(
  title: 'Privacy Policy for $kAppName',
  intro:
      '$kAppName ("we", "our", or "the app") is an independent, '
      'unofficial campus companion application designed for '
      'Universiti Malaysia Perlis (UniMAP) students, staff, and '
      'campus visitors. It is published by Neoh Kai Zhi, an individual '
      'developer. This Privacy Policy explains what information '
      'the app processes, why it is processed, and how it is handled. '
      'We follow a minimal-data approach and are committed to '
      'transparency about the information processed by the app and '
      'its third-party services.',
  sections: [
    LegalSection(
      number: '1',
      title: 'Information We Collect',
      lines: [
        'The app is designed to function primarily on your local '
            'device and does not require account creation or personal '
            'profile registration.',
      ],
    ),

    LegalSection(
      number: '1A',
      title: 'Location Data',
      lines: [
        '• **Location data used by the app:** The app may access precise or '
            'approximate location data from your mobile device while the app '
            'is running in the foreground and location access has been granted.',

        '• **Why the app uses it:** Location data is used to display your '
            'position on the campus map, show nearby points of interest, '
            'and assist with navigation between university campuses and '
            'transit stops. The app uses location only for features involving '
            'your own device location. It does not collect, receive, or '
            'process real-time GPS tracking data from UniMAP buses or other '
            'transit vehicles.',

        '• **Displaying your position on the map:** To show your live '
            'position as a marker on the campus map, the app uses the '
            'Mapbox SDK\'s built-in location component, which accesses '
            'your device\'s precise location directly in order to render '
            'that marker. This location is processed on your device for '
            'this display purpose and is not transmitted to any '
            'developer-operated server.',

        '• **Storage:** The developer does not operate a backend or central '
            'database that receives or stores your device location.',

        '• **Third-party map services (telemetry):** Separately from '
            'displaying your position, the Mapbox SDK may also send '
            'usage and telemetry data (such as map interactions and '
            'tile requests), together with device and network '
            'information (which can include your IP address), directly '
            'to Mapbox to provide and improve its mapping services. '
            'Mapbox describes some of this data as anonymized or '
            'de-identified, but we cannot independently verify how '
            'Mapbox collects or handles it; please see Mapbox\'s own '
            'privacy policy. The developer does not independently '
            'transmit your location to a developer-operated server for '
            'tracking or profiling.',
      ],
    ),

    LegalSection(
      number: '1B',
      title: 'App Preferences & Settings',
      lines: [
        '• **What we process:** User preferences and settings such as '
            'dark/light mode, selected language, map filter settings, '
            'preferred campus view, your pinned bus route and transit '
            'selections, your chosen timetable group, any changes you '
            'make to its classes, and class reminder settings, Student Hub layout and Home Screen shortcut '
            'settings, and a record that you accepted these documents (the '
            'version you accepted, the date and time you accepted it, and '
            'whether you have seen the introduction).',

        '• **Storage:** These preferences are stored locally on '
            'your device so that the app can remember your choices '
            'between launches. The app does not transmit these '
            'preferences to a server operated by the developer.',
      ],
    ),

    LegalSection(
      number: '1B-1',
      title: 'Home Screen Widget & Background Refresh',
      lines: [
        '• **What happens:** If you pin a transit route to your '
            'device\'s home screen widget, the app periodically '
            'recalculates and refreshes the widget in the background '
            '(roughly every six hours, and when you tap the widget\'s '
            'refresh button) so its displayed schedule stays current. '
            'The widget also redraws itself locally on your device '
            'between refreshes.',

        '• **What this involves:** This background refresh reads only '
            'the route and language preferences already stored '
            'locally on your device and recomputes the schedule '
            'locally. It does not access the network, does not '
            'collect location, and does not transmit any information '
            'off your device.',
      ],
    ),

    LegalSection(
      number: '1B-2',
      title: 'Timetable & Class Reminders',
      lines: [
        '• **What happens:** You can choose your programme and group '
            'from timetable data that is bundled inside the app, and '
            'edit, add or remove classes. The timetable is shown on '
            'your device, and your choice and changes are saved '
            'locally. If you turn on class reminders, the app asks for '
            'your device\'s notification permission and schedules '
            'notifications on your device for roughly the next three '
            'weeks. It updates them when you open the app and after '
            'your device restarts.',

        '• **What this involves:** Timetable display and reminders '
            'work entirely on your device. They do not access the '
            'network, do not collect location, and do not transmit '
            'any information off your device. You can turn reminders '
            'off in the app, or block notifications in your device\'s '
            'system settings.',
      ],
    ),

    LegalSection(
      number: '1C',
      title: 'Information We Do Not Collect',
      lines: [
        '• **UniMAP Credentials:** The app does not request, capture, '
            'or store your UniMAP student ID, password, portal login '
            'credentials, or academic records.',

        '• **Personal Information:** The app does not request or '
            'collect your name, email address, phone number, or '
            'student registration details as part of its normal '
            'functionality.',

        '• **User Accounts:** The app does not require you to create '
            'or maintain a personal account or profile.',
      ],
    ),

    LegalSection(
      number: '2',
      title: 'Third-Party Services and External Links',
      lines: [
        'To provide mapping functionality and convenient access to '
            'external resources, $kAppName uses third-party services '
            'and provides links to external websites.',

        '• **Mapbox:** The interactive campus map uses Mapbox SDK '
            'services. Displaying your live position on the map uses '
            'your device\'s precise location directly, on-device, as '
            'described in Section 1A. Separately, Mapbox\'s SDK may '
            'also send usage and telemetry data, together with device '
            'and network information (which can include your IP '
            'address), to Mapbox to provide and improve its mapping '
            'services. Mapbox handles such information according to '
            'its own privacy practices.',

        '• **Google Maps / Apple Maps (directions hand-off):** If you '
            'choose to open a place in your maps app, $kAppName opens '
            'a link to Google Maps (on Android) or Apple Maps (on iOS) '
            'containing that place\'s coordinates. Depending on your '
            'device, this may open the maps app or your web browser. '
            '$kAppName does not add your own location to that link, '
            'but the maps app or website you open may use your device '
            'location to calculate directions and handles information '
            'under its own privacy policy.',

        '• **External UniMAP Links & Portals:** The Student Hub '
            'section provides direct links to external UniMAP '
            'websites and portals, such as e-Learning, the OSI '
            'Portal, and the Library Catalog, and to UniMAP\'s pages '
            'on Facebook, Instagram, and TikTok, which are operated by '
            'those companies. When you open one of these links, you '
            'leave the app and interact directly with the external '
            'website. Those websites are governed by their respective '
            'privacy policies, terms, and security practices. We do '
            'not control or assume responsibility for the content, '
            'privacy practices, or security of external websites.',
      ],
    ),

    LegalSection(
      number: '2A',
      title: 'Cross-Border Data Transfers',
      lines: [
        '• **Mapbox:** Because the app uses Mapbox services, certain '
            'information processed by the Mapbox SDK may be transferred to '
            'and processed in countries outside Malaysia, including countries '
            'where Mapbox or its service providers operate.',
        '• **Purpose of transfer:** Such processing may be necessary for '
            'Mapbox to provide mapping, location-related, telemetry, and '
            'related services used by the app.',
        '• **Data protection:** Cross-border processing by Mapbox is subject '
            'to Mapbox\'s applicable privacy practices, terms, and data '
            'protection commitments. The developer does not independently '
            'transfer your location data to a developer-operated server.',
        '• **Your choices:** You control the app\'s access to your '
            'device location through your device\'s system permission '
            'settings. Turning location off stops the app from using '
            'your device location, but the map itself still loads from '
            'Mapbox, so map requests to Mapbox continue while you use '
            'the map. The app does not currently offer a separate '
            'setting to switch off Mapbox usage and telemetry data; if '
            'you do not want data sent to Mapbox, do not use the map '
            'feature.',
      ],
    ),

    LegalSection(
      number: '3',
      title: 'How We Use Information',
      lines: [
        'Information processed by the app is used only for the '
            'purposes necessary to provide its features and '
            'functionality, including:',

        '• Displaying interactive campus maps and, when permission '
            'is granted, showing your current position relative to '
            'campus facilities.',

        '• Displaying calculated transit schedules and service '
            'information based on your selected campus and the '
            'information available within the app.',

        '• Remembering your app preferences, such as theme, '
            'language, campus selection, and map filter settings.',

        'We do not sell, rent, or trade your personal information, '
            'and we do not share personal information with '
            'advertisers or marketers for targeted advertising. '
            'Third-party services such as Mapbox may process '
            'information as described in this Privacy Policy.',
      ],
    ),

    LegalSection(
      number: '4',
      title: 'Data Security',
      lines: [
        'The app does not maintain a centralized database of user '
            'accounts or user profiles. Most app preferences and '
            'functional data are therefore stored locally on your '
            'device rather than in a database operated by the '
            'developer.',

        'We nevertheless recommend protecting your device with '
            'appropriate security measures, such as a passcode, '
            'PIN, password, or biometric lock. No method of '
            'electronic storage or transmission can be guaranteed '
            'to be completely secure.',
      ],
    ),

    LegalSection(
      number: '5',
      title: 'Your Choices & Clearing Your Data',
      lines: [
        'Because the developer does not maintain a central user '
            'account or database containing your personal profile, '
            'there is generally no server-side account data to '
            'request deletion of. The data the app stores is on your '
            'device, and you can remove it in these ways:',

        '• **Reset app data (in the app):** Open Settings and choose '
            '"Reset app data". This erases the preferences and '
            'selections the app has saved on your device, including '
            'your language, theme, map filters, pinned bus route, '
            'timetable group, timetable edits and class reminders '
            '(scheduled reminders are cancelled), Student Hub layout, and your record of accepting these '
            'documents. The welcome and consent screens then appear '
            'again. It does not remove widgets or shortcuts you added '
            'to your home screen yourself (remove those through your '
            'launcher), and it does not change your device\'s '
            'location permission.',

        '• Clearing the app\'s storage from your device\'s system '
            'settings, or',

        '• Uninstalling the app, which normally removes the app\'s '
            'locally stored data from your device.',

        'Information that Mapbox receives while you use the map is '
            'held by Mapbox, not by the developer, so these steps '
            'cannot delete it; please see Mapbox\'s own privacy '
            'policy for your options.',

        'You can also disable location access at any time through '
            'your device\'s system permission settings. If location '
            'access is disabled, the app will not be able to use '
            'your device\'s location to show your position on the '
            'map.',
      ],
    ),

    LegalSection(
      number: '6',
      title: 'Children\'s Privacy',
      lines: [
        'The application is intended primarily for university '
            'students, staff, and general campus visitors. We do '
            'not knowingly collect personal information from '
            'children under the age of 13.',

        'If you believe that a child has provided personal '
            'information to the app, please contact us using the '
            'contact information provided below so that we can '
            'review the matter and take appropriate action.',
      ],
    ),

    LegalSection(
      number: '7',
      title: 'Changes to This Privacy Policy',
      lines: [
        'We may update this Privacy Policy from time to time to '
            'reflect changes to the app, its features, third-party '
            'services, or applicable legal requirements.',

        'When changes are made, we will update this page and revise '
            'the "Last Updated" date. Where appropriate, we may also '
            'provide additional notice before material changes take '
            'effect.',

        'We encourage you to review this Privacy Policy periodically '
            'to remain informed about how information is handled by '
            'the app.',
      ],
    ),

    LegalSection(
      number: '8',
      title: 'Contact Us',
      lines: [
        'If you have any questions, concerns, or feedback regarding '
            'this Privacy Policy or the app\'s privacy practices, '
            'please contact the developer at:',

        '• **Publisher:** Neoh Kai Zhi (individual developer)',

        '• **Email:** $kSupportEmail',
      ],
    ),
  ],
);

const LegalDocument kTermsOfService = LegalDocument(
  title: 'Terms of Service for $kAppName',
  intro:
      'Welcome to $kAppName. Please read these Terms of Service '
      '("Terms") carefully before using the application. By '
      'downloading, accessing, or using $kAppName, you acknowledge '
      'that you have read and understood these Terms. If you do not '
      'agree with these Terms, please do not use the application.',
  sections: [
    LegalSection(
      number: '1',
      title: 'General Information & Unofficial Status',
      lines: [
        '$kAppName is an independent, student-developed mobile '
            'application designed as a campus companion for students, '
            'staff, and visitors of Universiti Malaysia Perlis '
            '(UniMAP).',

        '• **No Official Affiliation:** $kAppName is **NOT** affiliated '
            'with, endorsed by, sponsored by, or officially connected '
            'to Universiti Malaysia Perlis (UniMAP), its administration, '
            'faculties, departments, or any other official body.',

        '• **Unofficial Information:** Information presented in the '
            'app is provided for general informational and convenience '
            'purposes. The app should not be considered an official '
            'UniMAP communication channel or authoritative source of '
            'university information.',

        '• **Trademarks:** University names, logos, acronyms, '
            'trademarks, and other third-party marks referenced by '
            'the app belong to their respective owners. Their use '
            'within the app does not imply endorsement or affiliation.',
      ],
    ),

    LegalSection(
      number: '2',
      title: 'License and Permitted Use',
      lines: [
        'Unless a separate open-source license is provided for '
            'specific portions of the app or its source code, the '
            'compiled application and its original content remain '
            'the property of the developer to the extent permitted '
            'by applicable law.',

        'Subject to these Terms, you are granted a limited, '
            'non-exclusive, non-transferable, and revocable license '
            'to download and use $kAppName for personal, '
            'non-commercial informational purposes on your personal '
            'device.',

        '• **Age:** You must be at least 13 years old to use the '
            'app. This is a rule of use that the app does not verify: '
            'it does not ask for your age or date of birth.',

        'You agree **NOT** to:',

        '• Use the app for any unlawful, fraudulent, or unauthorized '
            'purpose.',

        '• Reverse engineer, decompile, disassemble, or attempt to '
            'extract the source code of the app, except where such '
            'activity is expressly permitted by applicable law or '
            'a separate open-source license.',

        '• Modify, redistribute, sublicense, sell, or commercially '
            'exploit the app or its original content without '
            'appropriate authorization.',

        '• Misrepresent $kAppName as an official UniMAP application, '
            'service, communication channel, or university system.',

        '• Interfere with or intentionally disrupt the app or the '
            'third-party services on which certain features depend.',
      ],
    ),

    LegalSection(
      number: '3',
      title: 'Accuracy of Information & Map Limitations',
      lines: [
        'The application provides campus maps, calculated transit '
            'schedules, facility information, and shortcuts to '
            'external portals using a combination of third-party '
            'mapping services, static timetables, public information, '
            'and manually curated data.',

        '• **Estimated Transit Information:** Bus departure times, '
            'route sequences, and arrival estimates are calculated '
            'using available schedules and app-defined logic. They '
            'do **NOT** use live GPS tracking of transit vehicles. '
            'Actual departure and arrival times may differ due to '
            'traffic, weather, operational changes, driver breaks, '
            'route changes, delays, or other circumstances.',

        '• **Timetable and Reminders:** Class timetables are based on '
            'published UniMAP timetable data at the time of release and '
            'may change or contain errors. Class reminders are '
            'best-effort: your device may delay or not deliver them, for '
            'example because of battery saving or blocked notifications. '
            'They do not replace the official timetable.',

        '• **Map and Facility Information:** Map pins, facility '
            'locations, building markers, and other points of '
            'interest are maintained on a best-effort basis using '
            'available public information and mapping data. Some '
            'information may be incomplete, outdated, or inaccurate.',

        '• **Incomplete Map Coverage:** The app does not guarantee '
            'that every campus building, facility, road, pathway, '
            'or point of interest is represented or accurately '
            'positioned.',

        '• **User Verification:** Map, transit, schedule, and '
            'facility information should be treated as general '
            'reference information. For important or time-sensitive '
            'matters, such as examinations, lectures, official '
            'events, deadlines, or administrative requirements, '
            'users should verify information through official '
            'UniMAP sources.',

        '• **No Guarantee of Availability:** Information and '
            'features may become unavailable or change without '
            'notice, including when external data sources or '
            'third-party services change.',
      ],
    ),

    LegalSection(
      number: '4',
      title: 'Third-Party Services & External Websites',
      lines: [
        '$kAppName relies on certain third-party services and '
            'external websites to provide some of its functionality.',

        '• **Mapbox:** The interactive map uses Mapbox mapping '
            'services and SDK technology. Mapbox services are '
            'provided by Mapbox and are subject to Mapbox\'s own '
            'terms, policies, and service availability. The Mapbox '
            'attribution displayed within the app is provided as '
            'required by the applicable Mapbox terms.',

        '• **External UniMAP Portals & Social Pages:** The Student Hub '
            'provides shortcuts to external UniMAP websites and '
            'portals, including services such as e-Learning, the OSI '
            'Portal, and the Library Catalog, and links to UniMAP\'s '
            'pages on Facebook, Instagram, and TikTok. When you open '
            'an external website, you are interacting with that '
            'website directly and are subject to its own terms, '
            'policies, and practices.',

        '• **Google Maps / Apple Maps:** If you choose to open a '
            'place in your maps app, $kAppName opens Google Maps (on '
            'Android) or Apple Maps (on iOS) or your web browser with '
            'that place as the destination. Those services are '
            'provided by their operators and are subject to their own '
            'terms and privacy policies.',

        '• **Third-Party Availability:** The developer does not '
            'control and cannot guarantee the availability, accuracy, '
            'security, performance, or continued operation of '
            'third-party services or external websites.',

        '• **Third-Party Terms:** Your use of third-party services '
            'may be subject to additional terms and policies imposed '
            'by those service providers.',
      ],
    ),

    LegalSection(
      number: '5',
      title: 'Location Features',
      lines: [
        'Some map features may use your device\'s location services '
            'when you grant the required permission.',

        'Location functionality is intended to display your own '
            'device position and assist with map-related features. '
            '$kAppName does not provide live GPS tracking of UniMAP '
            'buses or other transit vehicles.',

        'You may disable location access through your device\'s '
            'system permission settings. Disabling location access '
            'may prevent certain location-based features from '
            'functioning.',
      ],
    ),

    LegalSection(
      number: '6',
      title: 'Emergency Contacts Disclaimer',
      lines: [
        'Emergency telephone numbers and contact shortcuts shown '
            'within the app, including UniMAP-related contacts and '
            '999, are provided for convenience and general reference.',

        '• The developer does not guarantee that a call placed '
            'through an in-app shortcut will connect successfully, '
            'reach the intended recipient, or be answered immediately.',

        '• Telephone numbers and emergency contact information may '
            'change. Users should verify important contact '
            'information through appropriate official sources where '
            'possible.',

        '• In a life-threatening emergency in Malaysia, call **999** '
            'directly using your phone\'s native emergency or phone '
            'dialer.',
      ],
    ),

    LegalSection(
      number: '7',
      title: 'Disclaimer of Warranties',
      lines: [
        '$kAppName is provided on an **"AS IS"** and **"AS AVAILABLE"** '
            'basis, to the maximum extent permitted by applicable '
            'law.',

        'The developer does not guarantee that:',

        '• The application will meet your specific requirements or '
            'expectations.',

        '• The application will always be available, uninterrupted, '
            'secure, timely, or error-free.',

        '• Information displayed in the application will always be '
            'complete, accurate, current, or suitable for a '
            'particular purpose.',

        '• Transit schedules, map locations, facility information, '
            'calendar dates, or other app content will remain '
            'unchanged or accurate at all times.',

        '• Third-party services, external websites, or linked '
            'UniMAP portals will remain available or operate without '
            'errors or interruptions.',
      ],
    ),

    LegalSection(
      number: '8',
      title: 'Limitation of Liability',
      lines: [
        'To the maximum extent permitted by applicable law, the '
            'developer of $kAppName will not be responsible for '
            'losses or damages arising from or related to your use '
            'of, or inability to use, the application or information '
            'provided through it.',

        'This includes, to the extent permitted by law, losses or '
            'consequences arising from:',

        '• Reliance on transit schedules, estimated travel times, '
            'map locations, facility information, or other '
            'informational content.',

        '• Missed transport, late arrivals, missed lectures, '
            'examinations, appointments, deadlines, or other '
            'activities resulting from inaccurate, incomplete, or '
            'outdated information.',

        '• Unavailability, errors, outages, security incidents, or '
            'changes affecting third-party websites or services.',

        '• Device, network, operating system, or connectivity '
            'problems outside the developer\'s control.',

        'Nothing in these Terms is intended to exclude or limit any '
            'liability or legal right that cannot lawfully be '
            'excluded or limited under applicable law.',
      ],
    ),

    LegalSection(
      number: '9',
      title: 'App Modifications & Discontinuation',
      lines: [
        'The developer may modify, update, suspend, restrict, or '
            'discontinue any feature, screen, content, or functionality '
            'of $kAppName at any time.',

        'Changes may be made without prior notice when reasonably '
            'necessary, including for maintenance, security, technical '
            'requirements, third-party service changes, or legal '
            'requirements.',

        'The developer is not obligated to maintain any particular '
            'feature or functionality indefinitely.',
      ],
    ),

    LegalSection(
      number: '10',
      title: 'Changes to These Terms',
      lines: [
        'We may update these Terms from time to time to reflect '
            'changes to the application, its features, third-party '
            'services, or applicable legal requirements.',

        'When changes are made, the updated Terms will be made '
            'available within the app and the "Last Updated" date '
            'will be revised.',

        'If the Terms change in a way that matters, the app will ask you '
            'to accept the new version before you continue, and it keeps '
            'a record of the version you accepted.',

        'If you continue to use $kAppName after updated Terms have '
            'been made available, your use of the application will '
            'be subject to the updated Terms, to the extent permitted '
            'by applicable law.',
      ],
    ),

    LegalSection(
      number: '11',
      title: 'Governing Law',
      lines: [
        'These Terms shall be governed by and construed in '
            'accordance with the laws of **Malaysia**, without '
            'regard to its conflict of law principles.',

        'Any rights or obligations that cannot legally be excluded '
            'or limited under Malaysian law will remain unaffected '
            'by these Terms.',
      ],
    ),

    LegalSection(
      number: '12',
      title: 'Contact Information',
      lines: [
        'If you have questions, concerns, or feedback regarding '
            'these Terms of Service or the operation of $kAppName, '
            'please contact the developer at:',

        '• **Publisher:** Neoh Kai Zhi (individual developer)',

        '• **Developer Email:** $kSupportEmail',
      ],
    ),
  ],
);
