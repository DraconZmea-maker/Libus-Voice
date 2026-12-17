import 'dart:typed_data';

/// Runtime adapter must implement the exported ONNX graph contracts.
/// No network calls are made by this controller.
abstract class XttsRuntime {
  Future<DecodeOutput> decode(Float32List conditioning, int conditioningFrames,
      Int64List text, Int64List audio);
  Future<Float32List> vocode(Float32List hidden, int frames, Float32List speaker);
}

class DecodeOutput {
  final Float32List logits;
  final Float32List hidden;
  final int frames;
  const DecodeOutput(this.logits, this.hidden, this.frames);
}

class XttsDecoder {
  final XttsRuntime runtime;
  XttsDecoder(this.runtime);

  Future<Float32List> synthesize({
    required Float32List conditioning,
    required int conditioningFrames,
    required Float32List speaker,
    required Int64List text,
    required int startToken,
    required int stopToken,
    int maxTokens = 400,
    bool Function()? cancelled,
    void Function(int)? onToken,
  }) async {
    if (conditioningFrames <= 0 ||
        conditioning.length != conditioningFrames * 1024 ||
        speaker.length != 512 || text.isEmpty ||
        maxTokens < 1 || maxTokens > 600) {
      throw ArgumentError('Invalid XTTS input');
    }
    final tokens = <int>[startToken];
    for (var i = 0; i < maxTokens; i++) {
      if (cancelled?.call() ?? false) throw StateError('Cancelled');
      final output = await runtime.decode(conditioning, conditioningFrames,
          text, Int64List.fromList(tokens));
      if (output.logits.isEmpty) throw StateError('Empty logits');
      var best = 0;
      for (var j = 0; j < output.logits.length; j++) {
        if (!output.logits[j].isFinite) throw StateError('Invalid logits');
        if (output.logits[j] > output.logits[best]) best = j;
      }
      if (best == stopToken) break;
      tokens.add(best);
      onToken?.call(tokens.length - 1);
    }
    if (tokens.length < 2) throw StateError('No speech tokens generated');
    if (cancelled?.call() ?? false) throw StateError('Cancelled');
    final result = await runtime.decode(conditioning, conditioningFrames,
        text, Int64List.fromList(tokens));
    final frames = tokens.length - 1;
    if (result.frames != tokens.length ||
        result.hidden.length != result.frames * 1024) {
      throw StateError('Unexpected hidden tensor shape');
    }
    final wave = await runtime.vocode(
        Float32List.sublistView(result.hidden, 0, frames * 1024),
        frames, speaker);
    if (wave.isEmpty || wave.any((v) => !v.isFinite)) {
      throw StateError('Invalid waveform');
    }
    return wave;
  }
}
