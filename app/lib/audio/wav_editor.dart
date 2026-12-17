import 'dart:math' as math;
import 'dart:typed_data';

class WavEditor {
  final int sampleRate;
  final int channels;
  final Float32List samples;
  WavEditor(this.sampleRate,this.channels,this.samples) {
    if(sampleRate<=0 || channels<1 || samples.length%channels!=0) {
      throw ArgumentError('Invalid PCM');
    }
  }
  int get frames=>samples.length~/channels;
  WavEditor trim(int start,int end) {
    if(start<0 || end>frames || start>=end) throw RangeError('Invalid range');
    return WavEditor(sampleRate,channels,Float32List.fromList(samples.sublist(start*channels,end*channels)));
  }
  WavEditor gain(double factor)=>WavEditor(sampleRate,channels,Float32List.fromList(samples.map((v)=>(v*factor).clamp(-1.0,1.0).toDouble()).toList()));
  WavEditor reverse() {
    final out=Float32List(samples.length);
    for(var i=0;i<frames;i++) {
      for(var c=0;c<channels;c++) {out[i*channels+c]=samples[(frames-1-i)*channels+c];}
    }
    return WavEditor(sampleRate,channels,out);
  }
  WavEditor fade(int fadeIn,int fadeOut) {
    if(fadeIn<0 || fadeOut<0) throw ArgumentError('Invalid fade');
    final out=Float32List(samples.length);
    for(var i=0;i<frames;i++) {
      final a=fadeIn==0?1.0:math.min(1.0,i/fadeIn);
      final b=fadeOut==0?1.0:math.min(1.0,(frames-1-i)/fadeOut);
      for(var c=0;c<channels;c++) {out[i*channels+c]=samples[i*channels+c]*a*b;}
    }
    return WavEditor(sampleRate,channels,out);
  }
  WavEditor append(WavEditor other) {
    if(other.sampleRate!=sampleRate || other.channels!=channels) throw ArgumentError('PCM format mismatch');
    final out=Float32List(samples.length+other.samples.length);
    out.setAll(0,samples);out.setAll(samples.length,other.samples);
    return WavEditor(sampleRate,channels,out);
  }
  Uint8List encodeWav() {
    final size=samples.length*2;
    final bytes=ByteData(44+size);
    void tag(int offset,String s){for(var i=0;i<s.length;i++){bytes.setUint8(offset+i,s.codeUnitAt(i));}}
    tag(0,'RIFF');bytes.setUint32(4,36+size,Endian.little);tag(8,'WAVE');tag(12,'fmt ');
    bytes.setUint32(16,16,Endian.little);bytes.setUint16(20,1,Endian.little);
    bytes.setUint16(22,channels,Endian.little);bytes.setUint32(24,sampleRate,Endian.little);
    bytes.setUint32(28,sampleRate*channels*2,Endian.little);bytes.setUint16(32,channels*2,Endian.little);
    bytes.setUint16(34,16,Endian.little);tag(36,'data');bytes.setUint32(40,size,Endian.little);
    for(var i=0;i<samples.length;i++){bytes.setInt16(44+i*2,(samples[i].clamp(-1.0,1.0)*32767).round(),Endian.little);}
    return bytes.buffer.asUint8List();
  }
}
