import '../../../theme/theme.dart';

/// One welcome page: its words, its pictures, and what a screen reader says
/// about them.
class OnboardingScene {
  /// Two lines, as written.
  final String heading;
  final String body;
  final String description;
  final List<WelcomePart> parts;

  const OnboardingScene({
    required this.heading,
    required this.body,
    required this.description,
    required this.parts,
  });
}

/// The four welcome pages.
final onboardingScenes = <OnboardingScene>[
  OnboardingScene(
    heading: 'Your mobile world,\nsimplified.',
    body: 'Buy, sell and repair smartphones, all in one place.',
    description:
        'A smiling boy holding up a new phone, with a shopping bag beside him',
    parts: AppWelcome.pages[0],
  ),
  OnboardingScene(
    heading: 'Premium phones.\nSmarter prices.',
    body: 'Discover new and certified refurbished smartphones at great prices.',
    description:
        'A smiling boy beside a parcel, with a phone and a safety shield',
    parts: AppWelcome.pages[1],
  ),
  OnboardingScene(
    heading: 'Sell your phone\neffortlessly.',
    body: 'Connect with buyers and sell your smartphone with confidence.',
    description: 'A seller hands a phone to a buyer',
    parts: AppWelcome.pages[2],
  ),
  OnboardingScene(
    heading: 'Give your phone\na second life.',
    body: 'Find convenient smartphone repair services near you.',
    description: 'A repair expert with a screwdriver and a phone',
    parts: AppWelcome.pages[3],
  ),
];
