import 'package:flutter/material.dart';

const teachingSubjects = ['ریاضی','علوم','انگلیسی','فارسی','عربی','فیزیک','شیمی','زیست شناسی','مطالعات اجتماعی','کامپیوتر','دینی','جغرافیا','تاریخ'];
const teachingGrades = ['اول','دوم','سوم','چهارم','پنجم','ششم','هفتم','هشتم','نهم','دهم','یازدهم','دوازدهم'];
const teachingModes = ['آنلاین','حضوری','هر دو'];
String _num(int n) => n.toString().replaceAllMapped(RegExp(r'[0-9]'),(m)=>'۰۱۲۳۴۵۶۷۸۹'[int.parse(m[0]!)]);

class TeachingProfileForm extends StatefulWidget {
  final Map<String,dynamic> initial;
  final Future<bool> Function(Map<String,dynamic>) onSave;
  const TeachingProfileForm({super.key,required this.initial,required this.onSave});
  @override State<TeachingProfileForm> createState()=>_TeachingProfileFormState();
}
class _TeachingProfileFormState extends State<TeachingProfileForm> {
  late Set<String> selected;
  late int hours,capacity;
  late String grade,mode;
  bool saving=false;
  String? notice;
  @override void initState(){super.initState(); final p=widget.initial;
    selected=Set<String>.from(p['subjects'] as List? ?? ['ریاضی']);
    hours=p['hours'] as int? ?? 12; capacity=p['capacity'] as int? ?? 10;
    grade=p['grade'] as String? ?? 'نهم';mode=p['mode'] as String? ?? 'آنلاین';
  }
  static const green=Color(0xff153f32),leaf=Color(0xff287354);
  Widget section(String text,IconData icon,Widget child)=>Container(width:double.infinity,margin:const EdgeInsets.only(bottom:12),padding:const EdgeInsets.all(15),decoration:BoxDecoration(color:Colors.white,border:Border.all(color:const Color(0xffe0e8df)),borderRadius:BorderRadius.circular(18)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[Icon(icon,color:leaf),const SizedBox(width:8),Expanded(child:Text(text,style:const TextStyle(fontWeight:FontWeight.bold,color:green,fontSize:16)))]),const SizedBox(height:12),child]));
  Widget number(String label,int value,ValueChanged<int> changed)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('${_num(value)} $label',style:const TextStyle(color:green,fontSize:24,fontWeight:FontWeight.bold)),Row(children:[IconButton(onPressed:saving||value==0?null:()=>setState(()=>changed(value-1)),icon:const Icon(Icons.remove_circle_outline),tooltip:'کاهش'),Expanded(child:Slider(value:value.toDouble(),min:0,max:100,divisions:100,label:_num(value),onChanged:saving?null:(v)=>setState(()=>changed(v.round())))),IconButton(onPressed:saving||value==100?null:()=>setState(()=>changed(value+1)),icon:const Icon(Icons.add_circle_outline),tooltip:'افزایش')])]);
  Widget choose(String label,String value,List<String> options,ValueChanged<String> change)=>DropdownButtonFormField<String>(value:value,isExpanded:true,decoration:InputDecoration(labelText:label),items:[for(final v in options)DropdownMenuItem(value:v,child:Text(v))],onChanged:saving?null:(v){if(v!=null)setState(()=>change(v));});
  @override Widget build(BuildContext context){final p=widget.initial;return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    const Text('ظرفیت و تخصص تدریس',style:TextStyle(fontSize:24,color:green,fontWeight:FontWeight.w800)),const SizedBox(height:8),const Text('درس‌ها و زمانی را که می‌توانی به دانش‌آموزان اختصاص دهی مشخص کن.'),const SizedBox(height:16),
    if(p.containsKey('remaining_hours')) section('ظرفیت فعلی',Icons.insights_outlined,Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('${_num(p['remaining_hours'] as int)} ساعت باقی‌مانده از ${_num(p['hours'] as int)} ساعت در ماه'),const SizedBox(height:6),Text('${_num(p['active_students'] as int)} دانش‌آموز فعال از ${_num(p['capacity'] as int)} نفر'),const SizedBox(height:6),Text('${_num(p['reserved_hours'] as int)} ساعت رزرو شده · ${_num(p['completed_hours'] as int)} ساعت برگزار شده در این ماه')])),
    section('درس‌های قابل تدریس',Icons.menu_book_outlined,Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('می‌توانی چند درس انتخاب کنی.'),const SizedBox(height:8),Wrap(spacing:8,runSpacing:6,children:[for(final s in teachingSubjects)FilterChip(label:Text(s),selected:selected.contains(s),onSelected:saving?null:(v)=>setState((){if(v){selected.add(s);}else{selected.remove(s);}notice=null;}))]),const SizedBox(height:14),choose('پایه تحصیلی',grade,teachingGrades,(v)=>grade=v),const SizedBox(height:12),choose('شیوه تدریس',mode,teachingModes,(v)=>mode=v)])),
    section('زمان داوطلبانه در ماه',Icons.schedule,number('ساعت',hours,(v)=>hours=v)),
    section('حداکثر دانش‌آموزان فعال',Icons.groups_outlined,number('نفر',capacity,(v)=>capacity=v)),
    const Text('هر کلاس فردی در این نسخه یک ساعت است. با صفر کردن زمان یا ظرفیت، پذیرش دانش‌آموز جدید متوقف می‌شود.',style:TextStyle(fontSize:12,color:Color(0xff64776b),height:1.7)),const SizedBox(height:12),
    if(notice!=null)Padding(padding:const EdgeInsets.only(bottom:10),child:Text(notice!,style:TextStyle(color:notice=='تغییرات ذخیره شد.'?leaf:Colors.red))),
    FilledButton(key:const ValueKey('save-teaching-profile'),onPressed:saving?null:()async{if(selected.isEmpty){setState(()=>notice='حداقل یک درس را انتخاب کن.');return;}setState((){saving=true;notice=null;});bool ok=false;try{ok=await widget.onSave({'subjects':selected.toList(),'hours':hours,'capacity':capacity,'grade':grade,'mode':mode});}catch(_){ok=false;}if(mounted)setState((){saving=false;notice=ok?'تغییرات ذخیره شد.':'ذخیره انجام نشد؛ دوباره تلاش کن.';});},style:FilledButton.styleFrom(minimumSize:const Size.fromHeight(48),backgroundColor:leaf),child:Text(saving?'در حال ذخیره…':'ذخیره تنظیمات تدریس'))
  ]);}
}
