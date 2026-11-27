import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'geo_catalog.dart';
import 'teaching_profile.dart';

const _green=Color(0xff153f32),_leaf=Color(0xff287354),_red=Color(0xffb42332);
const _server=String.fromEnvironment('API_URL');
class CloudPilot extends StatefulWidget {
  final GeoCatalog geo;
  const CloudPilot({super.key,required this.geo});
  @override State<CloudPilot> createState()=>_CloudPilotState();
}
class _CloudPilotState extends State<CloudPilot> {
  final url=TextEditingController(text:_server), username=TextEditingController(),password=TextEditingController(),name=TextEditingController(),invite=TextEditingController();
  String role='student',gender='female',province='تهران',city='تهران',region='2',hood='محله ثبت نشده',subject='ریاضی',grade='نهم',mode='آنلاین';
  String token='',error='',page='home'; bool register=false,busy=false,refreshing=false,hide=true;
  Map<String,dynamic>? user; List<Map<String,dynamic>> tutors=[],requests=[]; Timer? timer;
  bool get teacher=>user?['role']=='teacher';
  static const subjects=teachingSubjects,grades=teachingGrades,modes=teachingModes;
  Map<String,dynamic>? teachingData;
  static const statuses={'pending':'در انتظار پاسخ','accepted':'پذیرفته شده','rejected':'رد شده','completed':'برگزار شده','cancelled':'لغو شده'};
  @override void dispose(){timer?.cancel();for(final c in [url,username,password,name,invite]){c.dispose();}super.dispose();}
  Uri endpoint(String path,[Map<String,String>? query]){
    final base=Uri.tryParse(url.text.trim());
    if(base==null||base.host.isEmpty||base.userInfo.isNotEmpty||base.hasQuery||base.hasFragment||!['http','https'].contains(base.scheme))throw Exception('آدرس سرور معتبر نیست.');
    final h=base.host;final ip=h.split('.').map(int.tryParse).toList();final private=ip.length==4&&ip.every((x)=>x!=null&&x>=0&&x<=255)&&(ip[0]==10||ip[0]==127||(ip[0]==192&&ip[1]==168)||(ip[0]==172&&ip[1]!>=16&&ip[1]!<=31));
    if(base.scheme!='https'&&!private&&h!='localhost')throw Exception('سرور عمومی باید HTTPS داشته باشد.');
    return Uri.parse(base.toString().replaceFirst(RegExp(r'/+$'),'')+path).replace(queryParameters:query);
  }
  Future<dynamic> api(String method,String path,{Map<String,dynamic>? data,Map<String,String>? query})async{
    final uri=endpoint(path,query);final headers={'Content-Type':'application/json',if(token.isNotEmpty)'Authorization':'Bearer $token'};
    final req=http.Request(method,uri)..headers.addAll(headers);if(data!=null)req.body=jsonEncode(data);
    final streamed=await req.send().timeout(const Duration(seconds:12));final r=await http.Response.fromStream(streamed).timeout(const Duration(seconds:12));
    if(r.statusCode<200||r.statusCode>=300){final msgs={401:'نام کاربری، رمز یا نشست معتبر نیست.',403:'کد دعوت یا دسترسی معتبر نیست.',404:'درخواست پیدا نشد.',409:'درخواست تکراری است، ظرفیت کافی نیست یا وضعیت تغییر کرده.',422:'اطلاعات واردشده معتبر نیست یا معلم در دسترس نیست.'};throw Exception(msgs[r.statusCode]??'خطای سرور (${r.statusCode})');}
    return jsonDecode(utf8.decode(r.bodyBytes));
  }
  Future<void> work(Future<void> Function() f)async{if(busy)return;setState((){busy=true;error='';});try{await f();}catch(e){if(mounted)setState(()=>error=e is TimeoutException?'ارتباط با سرور برقرار نشد.':e.toString().replaceFirst('Exception: ',''));}finally{if(mounted)setState(()=>busy=false);}}
  Future<void> refresh({bool quiet=false})async{if(refreshing||token.isEmpty)return;refreshing=true;final old=token;try{final rows=await api('GET','/requests') as List;if(mounted&&token==old)setState(()=>requests=rows.map((x)=>Map<String,dynamic>.from(x as Map)).toList());}catch(e){if(!quiet&&mounted&&token==old)setState(()=>error='دریافت درخواست‌ها ممکن نبود؛ دوباره تلاش کن.');}finally{refreshing=false;}}
  Future<void> auth()async{await work(()async{final result=await api('POST',register?'/register':'/login',data:{'username':username.text.trim(),'password':password.text,if(register)...{'invite':invite.text,'name':name.text.trim(),'role':role,'gender':gender,'province':province,'city':city,'region':region,'hood':hood,'subject':subject,'grade':grade,'mode':mode}}) as Map;if(!mounted)return;setState((){token=result['token'] as String;user=Map<String,dynamic>.from(result['user'] as Map);page='home';password.clear();invite.clear();});await refresh();timer?.cancel();if(mounted)timer=Timer.periodic(const Duration(seconds:8),(_)=>refresh(quiet:true));});}
  void logout(){work(()async{await api('POST','/logout');timer?.cancel();if(mounted)setState((){token='';user=null;requests=[];tutors=[];teachingData=null;page='home';});});}
  void go(String p){setState((){page=p;if(p=='teaching')teachingData=null;});if(p=='classes'||p=='history')refresh();if(p=='teaching')loadTeaching();}
  Future<void> loadTeaching()=>work(()async{final p=Map<String,dynamic>.from(await api('GET','/teaching-profile') as Map);if(mounted)setState(()=>teachingData=p);});
  Future<bool> saveTeaching(Map<String,dynamic> data)async{bool ok=false;await work(()async{final p=Map<String,dynamic>.from(await api('PATCH','/teaching-profile',data:data) as Map);if(mounted)setState(()=>teachingData=p);ok=true;});return ok;}
  Widget teachingPage()=>teachingData==null?Column(children:[const Text('تنظیمات تدریس'),btn('دریافت تنظیمات',loadTeaching)]):TeachingProfileForm(initial:teachingData!,onSave:saveTeaching);
  Widget title(String t)=>Text(t,style:const TextStyle(fontSize:23,fontWeight:FontWeight.w800,color:_green,height:1.5));
  Widget caption(String t)=>Text(t,style:const TextStyle(fontSize:13,color:Color(0xff64776b),height:1.7));
  Widget card(Widget child)=>Container(width:double.infinity,margin:const EdgeInsets.only(bottom:12),padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:Colors.white,border:Border.all(color:const Color(0xffdce5da)),borderRadius:BorderRadius.circular(18)),child:child);
  Widget btn(String text,VoidCallback f)=>FilledButton(onPressed:busy?null:f,style:FilledButton.styleFrom(minimumSize:const Size.fromHeight(46)),child:Text(text,textAlign:TextAlign.center));
  Widget field(TextEditingController c,String label,{bool secret=false})=>Padding(padding:const EdgeInsets.only(bottom:12),child:TextField(controller:c,obscureText:secret&&hide,decoration:InputDecoration(labelText:label,suffixIcon:secret?IconButton(onPressed:()=>setState(()=>hide=!hide),icon:Icon(hide?Icons.visibility:Icons.visibility_off)):null)));
  Widget drop(String label,String v,List<String> opts,ValueChanged<String> change,{Map<String,String> names=const {}})=>Padding(padding:const EdgeInsets.only(bottom:10),child:DropdownButtonFormField<String>(key:ValueKey('$label/$v/${opts.length}'),value:opts.contains(v)?v:opts.first,isExpanded:true,decoration:InputDecoration(labelText:label),items:opts.map((x)=>DropdownMenuItem(value:x,child:Text(names[x]??x,overflow:TextOverflow.ellipsis))).toList(),onChanged:(x){if(x!=null)setState(()=>change(x));}));
  void resetHood()=>hood='محله ثبت نشده';
  void resetRegion(){region=widget.geo.regions(province,city).first;resetHood();}
  List<Widget> geoFields()=>[drop('استان',province,widget.geo.provinces.keys.toList(),(v){province=v;city=widget.geo.cities(v).first;resetRegion();}),drop('شهر',city,widget.geo.cities(province),(v){city=v;resetRegion();}),drop('منطقه',region,widget.geo.regions(province,city),(v){region=v;resetHood();}),drop('محله',hood,[...widget.geo.neighborhoods(province,city,region),'محله ثبت نشده'],(v)=>hood=v)];
  Widget authView()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(gradient:const LinearGradient(colors:[_green,_leaf]),borderRadius:BorderRadius.circular(26)),child:Column(children:[
      ClipOval(child:Image.asset('assets/brand/launcher.png',width:88,height:88,fit:BoxFit.cover)),
      const SizedBox(height:12),
      Text(register?'به جمع ما بپیوند':'دوباره خوش آمدی!',textAlign:TextAlign.center,style:const TextStyle(color:Colors.white,fontSize:23,fontWeight:FontWeight.bold)),
      const SizedBox(height:6),const Text('دانش از مردم، فرصت برای همه',textAlign:TextAlign.center,style:TextStyle(color:Color(0xffdcebc4),fontSize:13))
    ])),
    const SizedBox(height:16),
    Container(padding:const EdgeInsets.all(5),decoration:BoxDecoration(color:const Color(0xffe9efe6),borderRadius:BorderRadius.circular(16)),child:Row(children:[
      for(final r in [false,true]) Expanded(child:TextButton(style:TextButton.styleFrom(backgroundColor:register==r?Colors.white:Colors.transparent,foregroundColor:_green),onPressed:busy?null:()=>setState((){register=r;error='';}),child:Text(r?'ثبت‌نام':'ورود')))
    ])),const SizedBox(height:14),
    card(Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      title(register?'ایجاد حساب مشترک':'ورود به حساب مشترک'),
      caption('نسخه آزمایشی؛ فقط با اطلاعات ساختگی بزرگسالان و کد دعوت وارد شو.'),const SizedBox(height:14),
      field(username,'نام کاربری'),field(password,'رمز عبور (حداقل ۸ نویسه)',secret:true),
      if(register)...[field(invite,'کد دعوت'),field(name,'نام نمایشی'),drop('نقش',role,['student','teacher'],(v)=>role=v,names:const {'student':'دانش‌آموز','teacher':'معلم'}),drop('جنسیت',gender,['female','male'],(v)=>gender=v,names:{'female':role=='teacher'?'زن':'دختر','male':role=='teacher'?'مرد':'پسر'}),...geoFields(),if(role=='teacher')...filters()],
      btn(register?'ایجاد حساب':'ورود به حساب',auth),
      Center(child:TextButton(onPressed:busy?null:()=>setState(()=>register=!register),child:Text(register?'حساب دارم؛ ورود':'حساب ندارم؛ ثبت‌نام')))
    ])),
    card(ExpansionTile(initiallyExpanded:url.text.trim().isEmpty,tilePadding:EdgeInsets.zero,title:const Text('تنظیمات اتصال'),children:[field(url,'آدرس سرور'),caption('برای اتصال عمومی، سرور HTTPS لازم است. شبکه محلی فقط برای آزمایش است.')]))
  ]);
  List<Widget> filters()=>[drop('درس',subject,subjects,(v)=>subject=v),drop('پایه',grade,grades,(v)=>grade=v),drop('نوع آموزش',mode,modes,(v)=>mode=v)];
  Widget home(){final portrait=teacher?(user!['gender']=='female'?'teacher_woman':'teacher_man'):(user!['gender']=='female'?'student_girl':'student_boy');return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[title('سلام، ${user!['name']}!'),caption('${user!['city']}، ${user!['hood']}'),const SizedBox(height:12),Container(width:double.infinity,padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:_green,borderRadius:BorderRadius.circular(24)),child:Column(children:[ClipRRect(borderRadius:BorderRadius.circular(16),child:Image.asset('assets/portraits/$portrait.webp',width:150,height:140,fit:BoxFit.cover)),const SizedBox(height:12),Text(teacher?'دانش از مردم، فرصت برای همه':'با هم یاد می‌گیریم',textAlign:TextAlign.center,style:const TextStyle(color:Colors.white,fontSize:22,fontWeight:FontWeight.bold))])),const SizedBox(height:12),if(!teacher)btn('پیدا کردن معلم',()=>go('match')),if(teacher)...[btn('ظرفیت و تخصص تدریس',()=>go('teaching')),const SizedBox(height:8),btn('درخواست‌های آموزشی',()=>go('classes'))],const SizedBox(height:8),btn('کلاس‌ها و سوابق',()=>go('history')),const SizedBox(height:8),btn('حساب کاربری',()=>go('profile'))]);}
  Future<void> search()=>work(()async{final rows=await api('GET','/teachers',query:{'subject':subject,'grade':grade,'mode':mode}) as List;if(mounted)setState(()=>tutors=rows.map((x)=>Map<String,dynamic>.from(x as Map)).toList());});
  Widget match()=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[title('معلم مناسب من'),...filters(),btn('جست‌وجوی معلمان ثبت‌نام‌شده',search),const SizedBox(height:12),for(final t in tutors)card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[title('${t['name']}'),caption('${t['subject']} · ${t['grade']} · ${t['mode']}'),btn('ارسال درخواست رایگان',()=>work(()async{final chosen=mode=='هر دو'?(t['mode']=='هر دو'?'آنلاین':t['mode']):mode;await api('POST','/requests',data:{'teacher_id':t['id'],'subject':t['subject'],'grade':t['grade'],'mode':chosen});if(mounted){go('classes');await refresh();}}))])),if(tutors.isEmpty)caption('معلمی با این مشخصات یافت نشد.')]);
  Future<void> update(int id,String status,{String reason=''})=>work(()async{await api('PATCH','/requests/$id',data:{'status':status,'reason':reason});await refresh();});
  Future<void> reject(int id)async{String reason='';final v=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(scrollable:true,title:const Text('رد درخواست'),content:TextField(maxLength:160,maxLines:3,onChanged:(x)=>reason=x,decoration:const InputDecoration(labelText:'دلیل رد (اختیاری)')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('انصراف')),TextButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('رد درخواست',style:TextStyle(color:_red)))]));if(v==true&&mounted)await update(id,'rejected',reason:reason);}
  Widget requestCard(Map<String,dynamic> r){final status=r['status'] as String,id=r['id'] as int;return card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('${r['subject']} · ${teacher?r['student_name']:r['teacher_name']}',style:const TextStyle(fontWeight:FontWeight.bold,fontSize:16)),caption('پایه ${r['grade']} · ${r['mode']}'),Text(statuses[status]??status,style:TextStyle(fontWeight:FontWeight.bold,color:status=='rejected'?_red:status=='pending'?Colors.brown:_leaf)),if(status=='rejected'&&(r['reason'] as String).isNotEmpty)Text('دلیل: ${r['reason']}',style:const TextStyle(color:_red)),if(teacher&&status=='pending')... [btn('پذیرش درخواست',()=>update(id,'accepted')),TextButton(onPressed:busy?null:()=>reject(id),child:const Text('رد درخواست',style:TextStyle(color:_red)))],if(teacher&&status=='accepted')btn('ثبت کلاس برگزارشده',()=>update(id,'completed')),if(!teacher&&status=='pending')TextButton(onPressed:busy?null:()=>update(id,'cancelled'),child:const Text('لغو درخواست'))]));}
  Widget list(bool history){final rows=requests.where((r)=>history?['completed','rejected','cancelled'].contains(r['status']):true).toList();return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[title(history?'تاریخچه کلاس‌ها':'درخواست‌ها و کلاس‌ها'),caption('همگام‌سازی خودکار هر ۸ ثانیه در زمان باز بودن این بخش از برنامه.'),TextButton.icon(onPressed:()=>refresh(),icon:const Icon(Icons.refresh),label:const Text('به‌روزرسانی')),if(rows.isEmpty)card(caption('هنوز موردی ثبت نشده است.')),for(final r in rows)requestCard(r)]);}
  Widget profile()=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[title('حساب مشترک'),caption('${user!['name']} · ${teacher?'معلم':'دانش‌آموز'}'),caption('${user!['province']}، ${user!['city']}، ${user!['hood']}'),const SizedBox(height:12),if(teacher)...[btn('ظرفیت و تخصص تدریس',()=>go('teaching')),const SizedBox(height:8)],btn('خروج از حساب',logout)]);
  @override Widget build(BuildContext context)=>Scaffold(backgroundColor:const Color(0xfffafbf6),appBar:AppBar(title:const Text('به توان مردم'),backgroundColor:const Color(0xfffafbf6)),body:SafeArea(child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:500),child:ListView(padding:const EdgeInsets.all(16),children:[if(busy)const LinearProgressIndicator(),if(error.isNotEmpty)Text(error,style:const TextStyle(color:_red)),if(user!=null&&page!='home')TextButton(onPressed:()=>go('home'),child:const Text('بازگشت به خانه')),if(user==null)authView()else if(page=='home')home()else if(page=='match')match()else if(page=='classes')list(false)else if(page=='history')list(true)else if(page=='teaching')teachingPage()else profile()])))));
}
