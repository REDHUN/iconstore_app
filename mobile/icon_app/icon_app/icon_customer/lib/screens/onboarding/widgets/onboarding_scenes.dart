import 'package:flutter/material.dart';

import '../../../common/widgets/animations/animated_illustration.dart';

/// One onboarding beat: a layered illustration, a heading, and a line of copy.
class OnboardingScene {
  final String heading;
  final String body;
  final List<IllustrationLayer> layers;

  const OnboardingScene({
    required this.heading,
    required this.body,
    required this.layers,
  });
}

const _scenesDir = 'assets/illustrations/onboarding_scenes';

IllustrationLayer _layer(
  String name, {
  required Offset pivot,
  LayerEntrance entrance = LayerEntrance.fade,
  LayerLoop loop = LayerLoop.none,
  double delay = 0,
  double amplitude = 0.02,
  double phase = 0,
  double rotation = 0,
}) => IllustrationLayer(
  '$_scenesDir/$name.svg',
  pivot: pivot,
  entrance: entrance,
  loop: loop,
  delay: delay,
  amplitude: amplitude,
  phase: phase,
  rotation: rotation,
);

/// The four onboarding scenes.
final onboardingScenes = <OnboardingScene>[
  OnboardingScene(
    heading: 'Your mobile world,\nsimplified.',
    body: 'Buy, sell and repair smartphones — all in one place.',
    layers: [
      _layer(
        'scene1_base',
        pivot: const Offset(0.5, 0.5),
        entrance: LayerEntrance.scale,
      ),
      _layer(
        'scene1_floating_phone',
        pivot: const Offset(0.185, 0.556),
        entrance: LayerEntrance.rise,
        loop: LayerLoop.float,
        delay: 0.38,
        amplitude: 0.035,
      ),
      _layer(
        'scene1_shopping_bag',
        pivot: const Offset(0.806, 0.578),
        entrance: LayerEntrance.rise,
        loop: LayerLoop.float,
        delay: 0.46,
        amplitude: 0.03,
        phase: 0.4,
      ),
      _layer(
        'scene1_character',
        pivot: const Offset(0.49, 0.58),
        entrance: LayerEntrance.rise,
        delay: 0.1,
      ),
      _layer(
        'scene1_deco',
        pivot: const Offset(0.79, 0.16),
        entrance: LayerEntrance.scale,
        loop: LayerLoop.pulse,
        delay: 0.62,
      ),
    ],
  ),
  OnboardingScene(
    heading: 'Premium phones.\nSmarter prices.',
    body: 'Discover new and certified refurbished smartphones at great prices.',
    layers: [
      _layer(
        'scene2_base',
        pivot: const Offset(0.5, 0.5),
        entrance: LayerEntrance.scale,
      ),
      _layer(
        'scene2_shield',
        pivot: const Offset(0.215, 0.275),
        entrance: LayerEntrance.scale,
        loop: LayerLoop.pulse,
        delay: 0.55,
      ),
      _layer(
        'scene2_card',
        pivot: const Offset(0.77, 0.205),
        entrance: LayerEntrance.fall,
        loop: LayerLoop.float,
        delay: 0.34,
        amplitude: 0.022,
        phase: 0.5,
      ),
      _layer(
        'scene2_phone',
        pivot: const Offset(0.648, 0.393),
        entrance: LayerEntrance.rise,
        loop: LayerLoop.float,
        delay: 0.44,
        amplitude: 0.028,
      ),
      _layer(
        'scene2_check',
        pivot: const Offset(0.838, 0.398),
        entrance: LayerEntrance.scale,
        loop: LayerLoop.pulse,
        delay: 0.68,
        phase: 0.3,
      ),
      _layer(
        'scene2_parcel',
        pivot: const Offset(0.698, 0.72),
        entrance: LayerEntrance.rise,
        delay: 0.16,
      ),
      _layer(
        'scene2_character',
        pivot: const Offset(0.39, 0.625),
        entrance: LayerEntrance.slideLeft,
        delay: 0.08,
      ),
      _layer(
        'scene2_deco',
        pivot: const Offset(0.8, 0.53),
        entrance: LayerEntrance.scale,
        loop: LayerLoop.drift,
        delay: 0.76,
      ),
    ],
  ),
  OnboardingScene(
    heading: 'Sell your phone\neffortlessly.',
    body: 'Connect with buyers and sell your smartphone with confidence.',
    layers: [
      _layer(
        'scene3_base',
        pivot: const Offset(0.5, 0.5),
        entrance: LayerEntrance.scale,
      ),
      _layer(
        'scene3_verification',
        pivot: const Offset(0.5, 0.183),
        entrance: LayerEntrance.scale,
        loop: LayerLoop.pulse,
        delay: 0.7,
      ),
      _layer(
        'scene3_tags',
        pivot: const Offset(0.496, 0.19),
        entrance: LayerEntrance.fall,
        loop: LayerLoop.float,
        delay: 0.56,
        amplitude: 0.028,
      ),
      _layer(
        'scene3_seller',
        pivot: const Offset(0.306, 0.55),
        entrance: LayerEntrance.slideLeft,
        delay: 0.08,
      ),
      _layer(
        'scene3_buyer',
        pivot: const Offset(0.677, 0.55),
        entrance: LayerEntrance.slideRight,
        delay: 0.16,
      ),
      _layer(
        'scene3_phone',
        pivot: const Offset(0.5, 0.431),
        entrance: LayerEntrance.scale,
        loop: LayerLoop.drift,
        delay: 0.45,
        amplitude: 0.022,
      ),
      _layer(
        'scene3_deco',
        pivot: const Offset(0.497, 0.305),
        entrance: LayerEntrance.scale,
        loop: LayerLoop.pulse,
        delay: 0.6,
        phase: 0.25,
      ),
    ],
  ),
  OnboardingScene(
    heading: 'Give your phone\na second life.',
    body: 'Find convenient smartphone repair services near you.',
    layers: [
      _layer(
        'scene4_base',
        pivot: const Offset(0.5, 0.5),
        entrance: LayerEntrance.scale,
      ),
      _layer(
        'scene4_leaves',
        pivot: const Offset(0.5, 0.73),
        entrance: LayerEntrance.rise,
        loop: LayerLoop.float,
        delay: 0.2,
        amplitude: 0.012,
        phase: 0.6,
      ),
      _layer(
        'scene4_shield',
        pivot: const Offset(0.195, 0.55),
        entrance: LayerEntrance.scale,
        loop: LayerLoop.pulse,
        delay: 0.64,
      ),
      _layer(
        'scene4_sparkle',
        pivot: const Offset(0.308, 0.16),
        entrance: LayerEntrance.scale,
        loop: LayerLoop.drift,
        delay: 0.78,
        amplitude: 0.022,
      ),
      _layer(
        'scene4_screwdriver',
        pivot: const Offset(0.19, 0.3),
        entrance: LayerEntrance.fall,
        loop: LayerLoop.float,
        delay: 0.48,
        amplitude: 0.028,
      ),
      _layer(
        'scene4_wrench',
        pivot: const Offset(0.79, 0.21),
        entrance: LayerEntrance.fall,
        loop: LayerLoop.drift,
        delay: 0.56,
        amplitude: 0.024,
        phase: 0.3,
      ),
      _layer(
        'scene4_character',
        pivot: const Offset(0.5, 0.63),
        entrance: LayerEntrance.rise,
        delay: 0.1,
      ),
      _layer(
        'scene4_phone',
        pivot: const Offset(0.735, 0.478),
        entrance: LayerEntrance.scale,
        loop: LayerLoop.pulse,
        delay: 0.4,
      ),
      _layer(
        'scene4_deco',
        pivot: const Offset(0.73, 0.345),
        entrance: LayerEntrance.scale,
        loop: LayerLoop.pulse,
        delay: 0.7,
        phase: 0.45,
      ),
    ],
  ),
];

/// Every layer of every scene, flattened for artwork tests.
@visibleForTesting
List<IllustrationLayer> get onboardingLayers => [
  for (final scene in onboardingScenes) ...scene.layers,
];
