import 'package:flutter/animation.dart';

// Curve that linearly interpolates evenly spaced samples; overshoot is preserved.
class DsSampledCurve extends Curve {
  const DsSampledCurve(this.samples);

  final List<double> samples;

  @override
  double transformInternal(double t) {
    final x = t * (samples.length - 1);
    final i = x.floor().clamp(0, samples.length - 2);
    final f = x - i;
    return samples[i] + (samples[i + 1] - samples[i]) * f;
  }
}

abstract final class DsMotion {
  static const Curve spring = DsSampledCurve(_spr);
  static const Curve springBounce = DsSampledCurve(_sprb);
  static const Curve springOvershoot = DsSampledCurve(_sprov);
  static const Curve sheet = Cubic(.32, .72, 0, 1);
  static const Curve press = Cubic(.3, 1.6, .5, 1);
  static const Curve fade = Cubic(.25, .1, .25, 1);

  static const SpringDescription deckSpring = SpringDescription(
    mass: 1,
    stiffness: 190,
    damping: 25,
  );
  static const SpringDescription deckSpringReduced = SpringDescription(
    mass: 1,
    stiffness: 400,
    damping: 40,
  );

  static const List<double> _spr = [
    0,
    0.0179,
    0.0629,
    0.1244,
    0.1948,
    0.2688,
    0.3428,
    0.4142,
    0.4815,
    0.5438,
    0.6007,
    0.6521,
    0.698,
    0.7388,
    0.7748,
    0.8064,
    0.8339,
    0.8579,
    0.8787,
    0.8966,
    0.912,
    0.9253,
    0.9366,
    0.9463,
    0.9546,
    0.9616,
    0.9676,
    0.9727,
    0.977,
    0.9806,
    0.9837,
    0.9863,
    0.9885,
    0.9904,
    0.9919,
    0.9932,
    0.9943,
    0.9953,
    0.996,
    0.9967,
    1,
  ];
  static const List<double> _sprb = [
    0,
    0.0344,
    0.1214,
    0.2366,
    0.3627,
    0.4878,
    0.6041,
    0.7069,
    0.7939,
    0.8644,
    0.9189,
    0.9586,
    0.9853,
    1.0011,
    1.0085,
    1.0096,
    1.0066,
    1.0016,
    0.9961,
    0.991,
    0.987,
    0.9844,
    0.9831,
    0.9831,
    0.9841,
    0.9858,
    0.988,
    0.9904,
    0.9928,
    0.995,
    0.997,
    0.9985,
    0.9997,
    1.0005,
    1.001,
    1.0012,
    1.0012,
    1.001,
    1.0007,
    1.0004,
    1,
  ];
  static const List<double> _sprov = [
    0,
    0.0256,
    0.091,
    0.1813,
    0.2849,
    0.3929,
    0.4988,
    0.598,
    0.6877,
    0.7663,
    0.8333,
    0.8888,
    0.9335,
    0.9683,
    0.9945,
    1.0133,
    1.026,
    1.0337,
    1.0375,
    1.0384,
    1.0372,
    1.0345,
    1.0309,
    1.0269,
    1.0227,
    1.0187,
    1.0149,
    1.0116,
    1.0086,
    1.0061,
    1.004,
    1.0023,
    1.0011,
    1.0001,
    0.9994,
    0.999,
    0.9987,
    0.9985,
    0.9985,
    0.9986,
    1,
  ];
}
