import 'dart:io';
import 'package:flutter/material.dart';
import 'package:record/record.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
void main()=>runApp(const MaterialApp(debugShowCheckedModeBanner:false,home:Studio()));
class Studio extends StatefulWidget {
 const Studio({super.key});
 @override State<Studio> createState()=>_StudioState();
}
class _StudioState extends State<Studio>{
 final recorder=AudioRecorder(); final player=AudioPlayer();
 bool recording=false; String? path; String status='Готово'; double speed=1; double pitch=1;
 Future<void> run(Future<void> Function() f) async {try{await f();}catch(e){if(mounted)setState(()=>status='Ошибка: $e');}}
 Future<void> toggle() async {
 if(recording){final p=await recorder.stop(); if(mounted)setState((){recording=false;path=p;status='Запись сохранена';});}
 else {if(!await recorder.hasPermission())throw Exception('Нет доступа к микрофону');final d=await getApplicationDocumentsDirectory();await player.stop();await recorder.start(const RecordConfig(encoder:AudioEncoder.aacLc),path:'${d.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a');if(mounted)setState((){recording=true;status='Идёт запись';});}
 }
 Future<void> pick() async {final r=await FilePicker.platform.pickFiles(type:FileType.audio);if(r!=null&&mounted)setState(()=>path=r.files.single.path);}
 Future<void> play() async {if(path==null)return;await player.setFilePath(path!);await player.setSpeed(speed);if(!Platform.isIOS)await player.setPitch(pitch);if(mounted)setState(()=>status='Воспроизведение');await player.play();}
 @override void dispose(){recorder.dispose();player.dispose();super.dispose();}
 @override Widget build(BuildContext context)=>Theme(data:ThemeData.dark(useMaterial3:true).copyWith(colorScheme:ColorScheme.fromSeed(seedColor:Colors.deepPurple,brightness:Brightness.dark)),child:Scaffold(appBar:AppBar(title:const Text('Libus Voice')),body:ListView(padding:const EdgeInsets.all(24),children:[
 const Icon(Icons.graphic_eq,size:100,color:Colors.deepPurpleAccent),
 Text(status,textAlign:TextAlign.center),const SizedBox(height:20),
 FilledButton.icon(onPressed:()=>run(toggle),icon:Icon(recording?Icons.stop:Icons.mic),label:Text(recording?'Остановить':'Записать голос')),
 OutlinedButton(onPressed:recording?null:()=>run(pick),child:const Text('Импорт аудио')),
 if(path!=null)...[Text(path!.split('/').last),FilledButton(onPressed:recording?null:()=>run(play),child:const Text('Прослушать')),OutlinedButton(onPressed:()=>run(player.stop),child:const Text('Стоп')),OutlinedButton(onPressed:()=>run(() async {await Share.shareXFiles([XFile(path!)]);}),child:const Text('Поделиться оригиналом'))],
 Text('Скорость: ${speed.toStringAsFixed(2)}'),Slider(value:speed,min:0.5,max:2,onChanged:(v){setState(()=>speed=v);if(player.playing)run(() =>player.setSpeed(v));}),
 if(!Platform.isIOS)Text('Высота: ${pitch.toStringAsFixed(2)}'),if(!Platform.isIOS)Slider(value:pitch,min:0.5,max:2,onChanged:(v){setState(()=>pitch=v);run(() =>player.setPitch(v));}),
 if(Platform.isIOS)const Text('Изменение высоты голоса пока недоступно на iOS.'),
 const Text('Предварительная версия: эффекты применяются при прослушивании. Экспорт обработки и локальные модели ещё не реализованы.')
 ])));
}
