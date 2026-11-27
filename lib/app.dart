import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'needs_map.dart';
import 'geo_catalog.dart';
import 'cloud.dart';
import 'teaching_profile.dart';

const forest=Color(0xff153f32), leaf=Color(0xff287354), paper=Color(0xfffafbf6), muted=Color(0xff64776b), lime=Color(0xffdcebc4);
String latinDigits(String s)=>s.replaceAllMapped(RegExp(r'[۰-۹٠-٩]'),(m){final n=m[0]!.codeUnitAt(0);return (n>=0x06f0?n-0x06f0:n-0x0660).toString();});
String fa(Object n)=>n.toString().replaceAllMapped(RegExp(r'[0-9]'),(m)=>'۰۱۲۳۴۵۶۷۸۹'[int.parse(m[0]!)]);
class BetavanApp extends StatelessWidget {
  final GeoCatalog? initialGeo;
  const BetavanApp({super.key,this.initialGeo});
  @override Widget build(BuildContext context)=>MaterialApp(debugShowCheckedModeBanner:false,title:'به توان مردم',theme:ThemeData(useMaterial3:true,colorScheme:ColorScheme.fromSeed(seedColor:leaf),scaffoldBackgroundColor:paper,fontFamily:'Tahoma',inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:Colors.white,border:OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:const BorderSide(color:Color(0xffdce5da))))),builder:(context,child)=>Directionality(textDirection:TextDirection.rtl,child:child!),home:AppShell(initialGeo:initialGeo));
}
class Tutor {
  final String name,subject,mode,when; final List<String> grades;
  const Tutor(this.name,this.subject,this.mode,this.when,this.grades);
}
const tutors=[Tutor('سارا احمدی','ریاضی','حضوری','شنبه، ساعت ۱۷',['هشتم','نهم']),Tutor('علی رضایی','ریاضی','آنلاین','یکشنبه، ساعت ۱۸',['نهم','دهم']),Tutor('مریم حسینی','علوم','آنلاین','دوشنبه، ساعت ۱۶',['هفتم','هشتم','نهم']),Tutor('نیلوفر محمدی','انگلیسی','آنلاین','سه‌شنبه، ساعت ۱۷',['هشتم','نهم','دهم'])];
class DemoAccount {final String name,pin,role,gender,province,city,region,hood; const DemoAccount(this.name,this.pin,this.role,this.gender,this.province,this.city,this.region,this.hood);}
class AppShell extends StatefulWidget {final GeoCatalog? initialGeo; const AppShell({super.key,this.initialGeo}); @override State<AppShell> createState()=>_AppShellState();}
class _AppShellState extends State<AppShell> {
  String page='home',role='student',province='تهران',city='تهران',region='2',hood='سعادت آباد',subject='ریاضی',grade='نهم',mode='هر دو';
  String gender='female',name='کاربر نمونه';
  final demoGenders={'student':'female','teacher':'female'};
  bool signedIn=false, registering=false, hidePin=true;
  final nameInput=TextEditingController(), phoneInput=TextEditingController(), pinInput=TextEditingController();
  final accounts=<String,DemoAccount>{};
  final rejectionReasons=<int,String>{};
  final requestDates=<int,DateTime>{};
  final finishedDates=<int,DateTime>{};
  String historyFilter='همه';
  String authError='';
  String? activePhone;
  int teacherPersona=0;
  bool demoTeacherAll=true;
  bool historyLoaded=false;
  GeoCatalog? geo;
  String geoError='';
  Future<void> loadGeo() async {try{final result=await GeoCatalog.load();if(mounted)setState(()=>geo=result);}catch(_){if(mounted)setState(()=>geoError='خطا در بارگذاری فهرست جغرافیایی.');}}
  @override void initState(){super.initState();geo=widget.initialGeo;loadHistory();if(geo==null)loadGeo();}
  Future<void> loadHistory() async {try{final prefs=await SharedPreferences.getInstance();final settings=prefs.getString('demo_teaching_v7');if(settings!=null&&mounted){final p=Map<String,dynamic>.from(jsonDecode(settings) as Map);demoTeaching=p;hours=p['hours'] as int;}final raw=prefs.getString('demo_history_v3');if(raw!=null&&mounted){final data=jsonDecode(raw) as List;for(final row in data){final id=row['id'] as int;if(id<0||id>=tutors.length)continue;requests[id]=row['status'] as String;rejectionReasons[id]=row['reason'] as String? ?? '';final start=DateTime.tryParse(row['start'] as String? ?? '');final end=DateTime.tryParse(row['end'] as String? ?? '');if(start!=null)requestDates[id]=start;if(end!=null)finishedDates[id]=end;}}}catch(_){/* Local demo storage may not be available. */}if(mounted)setState(()=>historyLoaded=true);}
  Future<void> saveHistory() async {try{final prefs=await SharedPreferences.getInstance();await prefs.setString('demo_history_v3',jsonEncode(requests.entries.map((e)=>{'id':e.key,'status':e.value,'reason':rejectionReasons[e.key]??'','start':requestDates[e.key]?.toIso8601String(),'end':finishedDates[e.key]?.toIso8601String()}).toList()));}catch(_){if(mounted)toast('ذخیره محلی ممکن نبود؛ اطلاعات فقط در همین نشست باقی می‌مانند.');}}
  @override void dispose(){nameInput.dispose();phoneInput.dispose();pinInput.dispose();super.dispose();}
  String get portraitAsset=>'assets/portraits/${teacher?(gender=='female'?'teacher_woman':'teacher_man'):(gender=='female'?'student_girl':'student_boy')}.webp';
  String get roleName=>teacher?'معلم':'دانش‌آموز';
  String dateLabel(DateTime? d)=>d==null?'—':fa('${d.year}/${d.month.toString().padLeft(2,'0')}/${d.day.toString().padLeft(2,'0')}');
  void enterDemo(String r){if(!historyLoaded)return;setState((){activePhone=null;role=r;name=r=='teacher'?'معلم نمونه':'دانش‌آموز نمونه';gender=demoGenders[r]!;signedIn=true;page='home';authError='';demoTeacherAll=true;});}
  void authenticate(){if(!historyLoaded)return;final phone=latinDigits(phoneInput.text.trim()), pin=latinDigits(pinInput.text.trim()), n=nameInput.text.trim();
    if(!RegExp(r'^09[0-9]{9}$').hasMatch(phone)||!RegExp(r'^[0-9]{4,8}$').hasMatch(pin)){setState(()=>authError='شماره همراه نمونه باید ۱۱ رقم و رمز باید ۴ تا ۸ رقم باشد.');return;}
    if(registering){if(n.isEmpty||accounts.containsKey(phone)){setState(()=>authError=n.isEmpty?'نام نمایشی را وارد کن.':'این شماره قبلاً در این نشست ثبت شده است.');return;}accounts[phone]=DemoAccount(n,pin,role,gender,province,city,region,hood);}
    final a=accounts[phone];if(a==null||a.pin!=pin){setState(()=>authError='شماره همراه یا رمز معتبر نیست. در صورت نیاز، حساب محلی بساز.');return;}
    setState((){activePhone=phone;name=a.name;role=a.role;gender=a.gender;province=a.province;city=a.city;region=a.region;hood=a.hood;signedIn=true;page='home';authError='';pinInput.clear();demoTeacherAll=true;});
  }
  void signOut(){setState((){activePhone=null;signedIn=false;registering=false;authError='';pinInput.clear();page='home';});}

  void showProductAbout() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: const Text('درباره به توان مردم'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('نسخه ۰٫۸ · شبکه آموزش داوطلبانه و محله‌محور'),
            SizedBox(height: 12),
            Text('حساب محلی برای آشنایی با امکانات است. حساب‌ها تا پایان نشست و سوابق نمونه روی همین دستگاه نگهداری می‌شوند. سوابق نمونه بین نقش‌های نمایشی مشترک هستند.'),
            SizedBox(height: 10),
            Text('حساب مشترک به سرور آموزشی نیاز دارد. این نسخه برای آزمایش محدود با حساب‌های ساختگی بزرگسالان طراحی شده است؛ اطلاعات واقعی دانش‌آموزان وارد نشود.'),
            SizedBox(height: 10),
            Text('نقشه آموزشی شماتیک است و آمار نمونه، نشان‌دهنده وضعیت واقعی محله‌ها نیست.'),
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('بستن'))],
      ),
    );
  }

  Widget authPage(){
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(
        gradient:const LinearGradient(colors:[forest,Color(0xff24674c)],begin:Alignment.topRight,end:Alignment.bottomLeft),
        borderRadius:BorderRadius.circular(28)),child:Column(children:[
        Container(width:90,height:90,decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:lime.withOpacity(.65),width:2)),child:ClipOval(child:Image.asset('assets/brand/launcher.png',fit:BoxFit.cover))),
        const SizedBox(height:12),
        const Text('دانش از مردم، فرصت برای همه',textAlign:TextAlign.center,style:TextStyle(color:Colors.white,fontWeight:FontWeight.w800,fontSize:21,height:1.6)),
        const SizedBox(height:6),
        const Text('آموزش رایگان، از محله ما',textAlign:TextAlign.center,style:TextStyle(color:lime,fontSize:13)),
        const SizedBox(height:16),
        Row(mainAxisAlignment:MainAxisAlignment.center,children:[
          for(final image in ['student_girl','student_boy','teacher_woman','teacher_man'])
            Flexible(child:Padding(padding:const EdgeInsets.symmetric(horizontal:3),child:AspectRatio(aspectRatio:1,child:ClipOval(child:Image.asset('assets/portraits/$image.webp',fit:BoxFit.cover)))))
        ])
      ])),
      const SizedBox(height:20),
      title(registering?'ایجاد حساب کاربری':'خوش آمدی!',27),
      caption(registering?'نقش و اطلاعات آموزشی خود را انتخاب کن.':'برای ادامه وارد حساب کاربری شو.'),
      const SizedBox(height:14),
      Container(padding:const EdgeInsets.all(5),decoration:BoxDecoration(color:const Color(0xffe9efe6),borderRadius:BorderRadius.circular(16)),child:Row(children:[
        for(final r in [false,true]) Expanded(child:TextButton(key:ValueKey(r?'auth-signup-tab':'auth-login-tab'),style:TextButton.styleFrom(backgroundColor:registering==r?Colors.white:Colors.transparent,foregroundColor:forest,padding:const EdgeInsets.symmetric(vertical:12),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12))),onPressed:()=>setState((){registering=r;authError='';}),child:Text(r?'ثبت‌نام':'ورود',style:const TextStyle(fontWeight:FontWeight.bold))))
      ])),
      const SizedBox(height:14),
      panel(Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        caption('حساب محلی (پیش‌نمایش)؛ فقط اطلاعات ساختگی وارد کن.'),
        const SizedBox(height:12),
        if(registering)...[
          TextField(controller:nameInput,decoration:const InputDecoration(labelText:'نام نمایشی',prefixIcon:Icon(Icons.person_outline))),
          const SizedBox(height:12),
          dropdown('نقش',role,['student','teacher'],(v)=>role=v,labels:const {'student':'دانش‌آموز','teacher':'معلم داوطلب'}),
          dropdown('جنسیت',gender,['female','male'],(v)=>gender=v,labels:{'female':teacher?'زن':'دختر','male':teacher?'مرد':'پسر'}),
          Center(child:ClipOval(child:Image.asset(portraitAsset,width:72,height:72,fit:BoxFit.cover))),
          const SizedBox(height:12),...geoFields(),
        ],
        TextField(controller:phoneInput,keyboardType:TextInputType.phone,textDirection:TextDirection.ltr,decoration:const InputDecoration(labelText:'شماره همراه آزمایشی',hintText:'09120000000',prefixIcon:Icon(Icons.phone_android))),
        const SizedBox(height:12),
        TextField(controller:pinInput,keyboardType:TextInputType.number,obscureText:hidePin,textDirection:TextDirection.ltr,decoration:InputDecoration(labelText:'رمز عبور آزمایشی',prefixIcon:const Icon(Icons.lock_outline),suffixIcon:IconButton(onPressed:()=>setState(()=>hidePin=!hidePin),icon:Icon(hidePin?Icons.visibility_outlined:Icons.visibility_off_outlined)))),
        if(authError.isNotEmpty)...[const SizedBox(height:10),Text(authError,style:const TextStyle(color:Color(0xffb42332)))],
        const SizedBox(height:16),KeyedSubtree(key:const ValueKey('auth-submit'),child:primary(registering?'ایجاد حساب':'ورود به حساب',authenticate)),
        const SizedBox(height:8),
        Center(child:TextButton(onPressed:()=>setState((){registering=!registering;authError='';}),child:Text(registering?'حساب داری؟ وارد شو':'حساب نداری؟ ثبت‌نام کن')))
      ])),
      panel(Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        title('آموزش در کنار هم',16),caption('برای ارتباط آموزشی بین دستگاه‌ها، وارد حساب مشترک شو.'),const SizedBox(height:10),
        OutlinedButton(onPressed:()=>Navigator.of(context).push(MaterialPageRoute(builder:(_)=>CloudPilot(geo:geo!))),child:const Text('ورود به حساب مشترک',textAlign:TextAlign.center)),
        const Divider(),caption('آشنایی با محیط برنامه'),
        Wrap(spacing:8,runSpacing:4,children:[OutlinedButton(key:const ValueKey('auth-demo-student'),onPressed:()=>enterDemo('student'),child:const Text('محیط دانش‌آموز (نمونه)')),OutlinedButton(onPressed:()=>enterDemo('teacher'),child:const Text('محیط معلم (نمونه)'))]),
        const SizedBox(height:8),
        TextButton.icon(onPressed:showProductAbout,icon:const Icon(Icons.info_outline),label:const Text('درباره برنامه'))
      ]))
    ]);
  }
  Map<String,dynamic> demoTeaching={'subjects':teachingSubjects.toList(),'hours':12,'capacity':10,'grade':'نهم','mode':'هر دو'};
  int hours=12,points=120,question=0,correct=0; int? answer; bool finished=false;
  final requests=<int,String>{};
  bool get teacher=>role=='teacher';
  static const unknownHood='محله ثبت نشده';
  List<String> hoodOptions()=>[...geo!.neighborhoods(province,city,region),unknownHood];
  void resetHood(){hood=unknownHood;}
  void resetRegion(){region=geo!.regions(province,city).first;resetHood();}
  void resetCity(){city=geo!.cities(province).first;resetRegion();}
  List<Widget> geoFields()=>[
    dropdown('کشور','ایران',['ایران'],(_){}),
    dropdown('استان',province,geo!.provinces.keys.toList(),(v){province=v;resetCity();}),
    dropdown('شهر',city,geo!.cities(province),(v){city=v;resetRegion();}),
    dropdown('منطقه',region,geo!.regions(province,city),(v){region=v;resetHood();},labels:{for(final r in geo!.regions(province,city))r:r=='نامشخص'?'منطقه ثبت نشده':'منطقه ${fa(r)}'}),
    dropdown('محله',hood,hoodOptions(),(v)=>hood=v),
    if(!geo!.complete)caption('فهرست شهرها در این نسخه محلی محدود به مراکز استان‌هاست.'),
    if(geo!.neighborhoods(province,city,region).isEmpty)caption('فهرست محله‌های این محدوده هنوز موجود نیست.'),
  ];
  final questions=const [('۳x + ۵ = ۲۰',['۳','۵','۷','۱۵'],1,'۵ را از دو طرف کم کن و سپس بر ۳ تقسیم کن.'),('۲ به توان ۳',['۶','۹','۸','۱۲'],2,'۲ × ۲ × ۲ برابر ۸ است.'),('مساحت مربع با ضلع ۶',['۱۲','۳۶','۲۴','۱۸'],1,'مساحت مربع برابر ضلع ضربدر خودش است.')];
  void go(String p)=>setState(()=>page=p);
  void toast(String text)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(text,textDirection:TextDirection.rtl)));
  Widget title(String t,[double size=24])=>Text(t,style:TextStyle(fontSize:size,fontWeight:FontWeight.w800,color:forest,height:1.55));
  Widget caption(String t)=>Text(t,style:const TextStyle(fontSize:12,color:muted,height:1.7));
  Widget pill(String t)=>Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:6),decoration:BoxDecoration(color:const Color(0xffe7efe3),borderRadius:BorderRadius.circular(30)),child:Text(t,style:const TextStyle(fontSize:11,color:leaf,fontWeight:FontWeight.w600)));
  Widget primary(String t,VoidCallback action)=>FilledButton(style:FilledButton.styleFrom(backgroundColor:leaf,foregroundColor:Colors.white,minimumSize:const Size.fromHeight(46),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14))),onPressed:action,child:Text(t));
  Widget panel(Widget child)=>Container(margin:const EdgeInsets.only(bottom:10),padding:const EdgeInsets.all(15),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(19),border:Border.all(color:const Color(0xffe4e9df))),child:child);
  Widget glyph(IconData i,[Color c=leaf,Color bg=const Color(0xffe3eee4)])=>Container(width:43,height:43,decoration:BoxDecoration(color:bg,borderRadius:BorderRadius.circular(13)),child:Icon(i,color:c,size:23));
  Widget tile(String t,String d,IconData i,String target,{Color c=leaf,Color bg=const Color(0xffe3eee4)})=>Material(color:Colors.white,borderRadius:BorderRadius.circular(19),child:InkWell(borderRadius:BorderRadius.circular(19),onTap:()=>go(target),child:Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(borderRadius:BorderRadius.circular(19),border:Border.all(color:const Color(0xffe4e9df))),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[glyph(i,c,bg),const SizedBox(height:9),Text(t,style:const TextStyle(fontSize:13,fontWeight:FontWeight.bold,color:forest)),caption(d)]))));
  Widget grid(List<Widget> items)=>LayoutBuilder(builder:(context,c){final cols=c.maxWidth<290||MediaQuery.textScalerOf(context).scale(13)>19?1:2;final w=(c.maxWidth-(cols-1)*10)/cols;return Wrap(spacing:10,runSpacing:10,children:[for(final item in items)SizedBox(width:w,child:ConstrainedBox(constraints:const BoxConstraints(minHeight:132),child:item))]);});
  Widget dropdown(String label,String value,List<String> options,ValueChanged<String> change,{Map<String,String> labels=const {}})=>Padding(padding:const EdgeInsets.only(bottom:13),child:DropdownButtonFormField<String>(key:ValueKey(label+value+options.join()),value:options.contains(value)?value:null,isExpanded:true,decoration:InputDecoration(labelText:label),items:options.map((s)=>DropdownMenuItem(value:s,child:Text(labels[s]??s,overflow:TextOverflow.ellipsis))).toList(),onChanged:(s){if(s!=null)setState(()=>change(s));}));
  Widget hero(String tag,String heading,String subtitle,String button,VoidCallback action)=>LayoutBuilder(builder:(context,c){final stacked=c.maxWidth<290||MediaQuery.textScalerOf(context).scale(22)>29;final text=Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[Text(tag,style:const TextStyle(color:lime,fontSize:11,fontWeight:FontWeight.bold)),const SizedBox(height:8),Text(heading,style:const TextStyle(color:Colors.white,fontSize:22,fontWeight:FontWeight.w800,height:1.5)),const SizedBox(height:6),Text(subtitle,style:const TextStyle(color:Color(0xffd8e7db),fontSize:12,height:1.7)),const SizedBox(height:13),FilledButton(style:FilledButton.styleFrom(backgroundColor:lime,foregroundColor:forest,padding:const EdgeInsets.symmetric(horizontal:12,vertical:10)),onPressed:action,child:Text(button,style:const TextStyle(fontSize:11,fontWeight:FontWeight.bold)))]);final art=ClipRRect(borderRadius:BorderRadius.circular(18),child:AspectRatio(aspectRatio:0.86,child:Image.asset(portraitAsset,fit:BoxFit.cover,alignment:Alignment.topCenter)));return Container(margin:const EdgeInsets.symmetric(vertical:15),padding:const EdgeInsets.all(17),decoration:BoxDecoration(gradient:const LinearGradient(colors:[forest,Color(0xff22634a)],begin:Alignment.topRight,end:Alignment.bottomLeft),borderRadius:BorderRadius.circular(25)),child:stacked?Column(mainAxisSize:MainAxisSize.min,children:[SizedBox(width:140,child:art),const SizedBox(height:12),text]):Row(children:[Expanded(flex:6,child:text),const SizedBox(width:8),Expanded(flex:4,child:art)]));});
  Widget home()=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[Expanded(child:TextButton.icon(onPressed:()=>go('location'),icon:const Icon(Icons.location_on_outlined,size:18),label:Text('$city، $hood',overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:12)))),const SizedBox(width:6),pill('✦ ${fa(points)} امتیاز')]),title('سلام، $name!'),caption(teacher?'با هر ساعت آموزش، فرصتی تازه بساز.':'آماده‌ای امروز یک چیز تازه یاد بگیری؟'),hero(teacher?'بانک زمان آموزشی':'هر محله، یک فرصت',teacher?'${fa(hours)} ساعت برای آموزش':'آینده را با هم می‌سازیم.',teacher?'ظرفیت داوطلبانه این ماه':'با معلمان داوطلب، رایگان یاد بگیر.',teacher?'مدیریت زمان':'معلمم رو پیدا کنم',()=>go(teacher?'bank':'match')),title(teacher?'فعالیت‌های من':'دنیای یادگیری من',17),const SizedBox(height:12),grid([tile(teacher?'درخواست‌های آموزشی':'پیدا کردن معلم',teacher?'پذیرش و مدیریت':'آموزش رایگان',teacher?Icons.chat_bubble_outline:Icons.search,teacher?'classes':'match'),tile(teacher?'ظرفیت و تخصص تدریس':'بازی و یادگیری',teacher?'درس‌ها، زمان و تعداد دانش‌آموز':'تمرین روزانه',teacher?Icons.schedule:Icons.sports_esports_outlined,teacher?'bank':'game',c:const Color(0xff9b7330),bg:const Color(0xfff6ecd5)),tile('کلاس‌های من','برنامه جلسات',Icons.calendar_month_outlined,'classes',c:const Color(0xff587aa3),bg:const Color(0xffe6edf7)),tile('محله من','با هم یاد بگیریم',Icons.groups_outlined,'hood',c:const Color(0xff8c6a9f),bg:const Color(0xffeee8f4))]),const SizedBox(height:20),if(teacher)...[grid([tile('نقشه نیازهای آموزشی','محله‌های مختلف',Icons.map_outlined,'map'),tile('تاریخچه فعالیت‌ها','برگزارشده و ردشده',Icons.history,'history')]),const SizedBox(height:16)],title('پیشنهاد امروز',17),const SizedBox(height:10),panel(Row(children:[glyph(teacher?Icons.schedule:Icons.menu_book),const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[title(teacher?'یک ساعت آموزش داوطلبانه':'چالش ریاضی',14),caption(teacher?'زمانت را به اشتراک بگذار':'۳ سؤال، ۵ دقیقه')])),TextButton(onPressed:()=>go(teacher?'bank':'game'),child:const Text('شروع'))]))]);
  Widget match()=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[title('معلم مناسب من'),caption('درس، پایه و شیوه یادگیری را مشخص کن.'),const SizedBox(height:16),dropdown('درس',subject,['ریاضی','علوم','انگلیسی'],(v)=>subject=v),dropdown('پایه',grade,['هفتم','هشتم','نهم','دهم'],(v)=>grade=v),dropdown('نوع آموزش',mode,['هر دو','حضوری','آنلاین'],(v)=>mode=v),title('معلمان پیشنهادی',17),const SizedBox(height:10),for(final entry in tutors.asMap().entries.where((e)=>e.value.subject==subject&&e.value.grades.contains(grade)&&(mode=='هر دو'||e.value.mode==mode))) panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[glyph(Icons.person_outline),const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[title(entry.value.name,15),caption('${entry.value.subject} · معلم نمونه')])),pill('رایگان')]),const SizedBox(height:10),caption('${entry.value.mode} · ${entry.value.when}'),const SizedBox(height:12),primary(requests.containsKey(entry.key)?'مشاهده درخواست':'درخواست کلاس',(){setState((){requests.putIfAbsent(entry.key,()=>'در انتظار پاسخ');requestDates.putIfAbsent(entry.key,()=>DateTime.now());page='classes';});saveHistory();})])),if(!tutors.any((t)=>t.subject==subject&&t.grades.contains(grade)&&(mode=='هر دو'||t.mode==mode))) panel(caption('معلمی با این مشخصات در فهرست نمونه یافت نشد.'))]);
  Color statusColor(String value)=>value=='رد شده'?const Color(0xffb42332):value=='در انتظار پاسخ'?const Color(0xff936315):leaf;
  Widget statusPill(String value){final c=statusColor(value);return Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:6),decoration:BoxDecoration(color:c.withOpacity(.10),borderRadius:BorderRadius.circular(30)),child:Text(value,style:TextStyle(fontSize:11,fontWeight:FontWeight.bold,color:c)));}
  Future<void> reject(int id) async {String reason='';final result=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(scrollable:true,title:const Text('رد درخواست آموزشی'),content:Column(mainAxisSize:MainAxisSize.min,children:[const Text('در صورت تمایل دلیل رد درخواست را بنویس. این متن به دانش‌آموز نمایش داده می‌شود.'),const SizedBox(height:12),TextField(onChanged:(v)=>reason=v,maxLength:160,maxLines:3,decoration:const InputDecoration(hintText:'مثلاً در این زمان فرصت تدریس ندارم (اختیاری)'))]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('انصراف')),FilledButton(style:FilledButton.styleFrom(backgroundColor:const Color(0xffb42332)),onPressed:()=>Navigator.pop(ctx,reason.trim()),child:const Text('تأیید رد درخواست'))]));if(!mounted||result==null)return;setState((){requests[id]='رد شده';rejectionReasons[id]=result;finishedDates[id]=DateTime.now();});saveHistory();}
  Widget requestCard(MapEntry<int,String> e,{bool history=false}){final t=tutors[e.key];final rejected=e.value=='رد شده', pending=e.value=='در انتظار پاسخ', accepted=e.value=='پذیرفته شده';return panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[Expanded(child:title('${t.subject} · ${t.name}',14)),statusPill(e.value)]),const SizedBox(height:8),caption('${t.when} · ${t.mode}'),caption('ثبت درخواست: ${dateLabel(requestDates[e.key])}'),if(history)caption('ثبت نتیجه: ${dateLabel(finishedDates[e.key])}'),if(rejected)...[const SizedBox(height:9),Container(width:double.infinity,padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:const Color(0xffffeeee),borderRadius:BorderRadius.circular(10)),child:Text((rejectionReasons[e.key]??'').isEmpty?'درخواست رد شده است.': 'دلیل رد درخواست: ${rejectionReasons[e.key]}',style:const TextStyle(color:Color(0xffb42332),fontSize:12)))],if(!history&&pending)...[const SizedBox(height:12),if(teacher)Row(children:[Expanded(child:primary('پذیرش',(){if(!demoCanAccept(e.key)){toast('درس یا ظرفیت تدریس کافی نیست. تنظیمات تدریس را بررسی کن.');return;}setState(()=>requests[e.key]='پذیرفته شده');saveHistory();})),const SizedBox(width:8),Expanded(child:OutlinedButton(style:OutlinedButton.styleFrom(foregroundColor:const Color(0xffb42332)),onPressed:()=>reject(e.key),child:const Text('رد درخواست')))])else TextButton(onPressed:(){setState((){requests.remove(e.key);requestDates.remove(e.key);rejectionReasons.remove(e.key);finishedDates.remove(e.key);});saveHistory();},child:const Text('لغو درخواست'))],if(!history&&teacher&&accepted)...[const SizedBox(height:10),primary('ثبت کلاس برگزارشده',(){setState((){requests[e.key]='برگزار شده';finishedDates[e.key]=DateTime.now();});saveHistory();})]]));}
  Widget classes(){final items=requests.entries.where((e)=>!teacher||demoTeacherAll||e.key==teacherPersona).toList();final active=items.where((e)=>e.value=='در انتظار پاسخ'||e.value=='پذیرفته شده').toList();return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[title(teacher?'درخواست‌های آموزشی':'کلاس‌های من'),caption('وضعیت درخواست‌ها و برنامه جلسات'),if(teacher)caption('درخواست‌های آموزشی نمونه'),if(teacher)...[const SizedBox(height:10),primary('تاریخچه کلاس‌ها و درخواست‌ها',()=>go('history')),const SizedBox(height:10)],if((teacher?active:items).isEmpty)panel(caption('هنوز درخواست فعالی ثبت نشده است.')),for(final e in (teacher?active:items))requestCard(e)]);}
  Widget historyPage(){final rows=requests.entries.where((e)=>(e.value=='رد شده'||e.value=='برگزار شده')&&(demoTeacherAll||e.key==teacherPersona)&&(historyFilter=='همه'||e.value==historyFilter)).toList()..sort((a,b)=>(finishedDates[b.key]??DateTime(2000)).compareTo(finishedDates[a.key]??DateTime(2000)));return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[title('تاریخچه فعالیت‌های آموزشی'),caption('سوابق کلاس‌های برگزارشده و درخواست‌های ردشده'),const SizedBox(height:12),dropdown('فیلتر تاریخچه',historyFilter,['همه','برگزار شده','رد شده'],(v)=>historyFilter=v),if(rows.isEmpty)panel(caption('هنوز سابقه‌ای در این بخش ثبت نشده است.')),for(final e in rows)requestCard(e,history:true)]);}
  Widget location()=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[title('محله‌ات کجاست؟'),caption('فقط محدوده عمومی را انتخاب کن؛ آدرس منزل لازم نیست.'),const SizedBox(height:18),panel(const Center(child:Icon(Icons.map_outlined,size:100,color:leaf))),...geoFields(),caption('فهرست محله‌ها فعلاً مناطق ۱ تا ۶ تهران را پوشش می‌دهد.'),const SizedBox(height:12),primary('تأیید و ادامه',(){final p=activePhone;if(p!=null&&accounts.containsKey(p)){final a=accounts[p]!;accounts[p]=DemoAccount(a.name,a.pin,a.role,a.gender,province,city,region,hood);}go('home');})]);
  Widget profile()=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[title('حساب کاربری'),const SizedBox(height:14),panel(Row(children:[ClipRRect(borderRadius:BorderRadius.circular(14),child:Image.asset(portraitAsset,width:64,height:64,fit:BoxFit.cover)),const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[title(name,16),caption('$roleName · $province، $city، $hood')]))])),dropdown('تصویر متناسب با جنسیت',gender,['female','male'],(v){gender=v;demoGenders[role]=v;},labels:{'female':teacher?'زن':'دختر','male':teacher?'مرد':'پسر'}),panel(Row(children:[Expanded(child:title('محدوده آموزشی',14)),TextButton(onPressed:()=>go('location'),child:const Text('تغییر محله'))])),if(teacher)...[dropdown('فیلتر معلمان نمونه',demoTeacherAll?'همه':teacherPersona.toString(),['همه',...List.generate(tutors.length,(i)=>i.toString())],(v){demoTeacherAll=v=='همه';if(!demoTeacherAll)teacherPersona=int.parse(v);},labels:{'همه':'همه معلمان نمونه',for(var i=0;i<tutors.length;i++)i.toString():tutors[i].name}),primary('ظرفیت و تخصص تدریس',()=>go('bank')),const SizedBox(height:10),primary('تاریخچه فعالیت‌ها',()=>go('history')),const SizedBox(height:10),primary('نقشه نیازهای آموزشی',()=>go('map')),const SizedBox(height:10)],OutlinedButton(onPressed:signOut,child:const Text('خروج از حساب')),const Divider(),caption('مشاهده سایر نقش‌ها (پیش‌نمایش)'),Row(children:[Expanded(child:TextButton(onPressed:()=>enterDemo('student'),child:const Text('محیط دانش‌آموز (نمونه)'))),Expanded(child:TextButton(onPressed:()=>enterDemo('teacher'),child:const Text('محیط معلم (نمونه)')))]),TextButton.icon(onPressed:showProductAbout,icon:const Icon(Icons.info_outline),label:const Text('درباره برنامه'))]);
  Widget bank(){final active=requests.values.where((s)=>s=='پذیرفته شده').length;final now=DateTime.now();final completed=requests.entries.where((e){final d=finishedDates[e.key];return e.value=='برگزار شده'&&d!=null&&d.year==now.year&&d.month==now.month;}).length;return TeachingProfileForm(initial:{...demoTeaching,'remaining_hours':(hours-active-completed).clamp(0,100).toInt(),'active_students':active,'reserved_hours':active,'completed_hours':completed},onSave:(p)async{final prefs=await SharedPreferences.getInstance();final ok=await prefs.setString('demo_teaching_v7',jsonEncode(p));if(ok&&mounted)setState((){demoTeaching=p;hours=p['hours'] as int;});return ok;});}
  bool demoCanAccept(int id){final active=requests.values.where((s)=>s=='پذیرفته شده').length;final now=DateTime.now();final completed=requests.entries.where((e){final d=finishedDates[e.key];return e.value=='برگزار شده'&&d!=null&&d.year==now.year&&d.month==now.month;}).length;return (demoTeaching['subjects'] as List).contains(tutors[id].subject)&&active<(demoTeaching['capacity'] as int)&&active+completed<hours;}
  Widget hoodPage()=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[title('محله من'),if(teacher)...[const SizedBox(height:12),primary('نقشه نیازهای آموزشی محله‌ها',()=>go('map'))],hero('جامعه آموزشی محلی',hood,'هر محله، یک فرصت برای یادگیری','تغییر محله',()=>go('location')),Row(children:[Expanded(child:panel(Column(children:[title('۲۴'),caption('معلم داوطلب')]))),const SizedBox(width:10),Expanded(child:panel(Column(children:[title('۱۸۶'),caption('ساعت آموزش')])))]),title('نیازهای آموزشی محله',17),const SizedBox(height:10),for(final e in {'ریاضی':75,'علوم':50,'انگلیسی':38}.entries)panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[Expanded(child:title(e.key,14)),caption('${fa(e.value)} درخواست نمونه')]),const SizedBox(height:10),LinearProgressIndicator(value:e.value/100,borderRadius:BorderRadius.circular(10),minHeight:8)])),caption('آمار نمونه؛ داده واقعی محله هنوز ثبت نشده است.')]);
  Widget learn()=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[title('مسیر یادگیری من'),hero('پیشرفت شخصی','${fa(points)} امتیاز','هر تمرین، یک قدم رو به جلو','چالش روزانه',()=>go('game')),for(final s in ['ریاضی','علوم','انگلیسی'])panel(Row(children:[glyph(Icons.menu_book),const SizedBox(width:10),Expanded(child:title(s,15)),TextButton(onPressed:()=>setState((){subject=s;page='match';}),child:const Text('یادگیری'))]))]);
  Widget game(){final q=questions[question];return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[title(finished?'چالش تکمیل شد!':'چالش ریاضی'),if(finished)...[hero('نتیجه تمرین','${fa(correct)} از ۳','${fa(correct*20)} امتیاز کسب شد','بازگشت',()=>go('home')),primary('تمرین دوباره',()=>setState((){question=0;correct=0;answer=null;finished=false;}))]else...[caption('سؤال ${fa(question+1)} از ۳'),const SizedBox(height:10),LinearProgressIndicator(value:(question+1)/3),const SizedBox(height:18),panel(Padding(padding:const EdgeInsets.symmetric(vertical:20),child:Center(child:title(q.$1,24)))),for(var i=0;i<q.$2.length;i++)Padding(padding:const EdgeInsets.only(bottom:9),child:OutlinedButton(style:OutlinedButton.styleFrom(minimumSize:const Size.fromHeight(48),backgroundColor:answer!=null&&i==q.$3?const Color(0xffe3f2e3):answer==i?const Color(0xffffe4e4):Colors.white,disabledBackgroundColor:answer!=null&&i==q.$3?const Color(0xffe3f2e3):answer==i?const Color(0xffffe4e4):Colors.white,disabledForegroundColor:answer!=null&&i==q.$3?leaf:answer==i?const Color(0xffb42332):muted,side:BorderSide(color:answer!=null&&i==q.$3?leaf:answer==i?const Color(0xffb42332):const Color(0xffdce5da))),onPressed:answer!=null?null:()=>setState((){answer=i;if(i==q.$3){correct++;points+=20;}}),child:Row(children:[Expanded(child:Text(q.$2[i])),if(answer!=null&&i==q.$3)const Icon(Icons.check_circle,color:leaf),if(answer==i&&i!=q.$3)const Icon(Icons.cancel,color:Color(0xffb42332))]))),if(answer!=null)...[panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(answer==q.$3?'آفرین!':'پاسخ اشتباه بود؛ پاسخ صحیح: ${q.$2[q.$3]}',style:TextStyle(fontSize:16,fontWeight:FontWeight.bold,color:answer==q.$3?leaf:const Color(0xffb42332))),caption(q.$4)])),primary(question==2?'مشاهده نتیجه':'سؤال بعدی',()=>setState((){if(question==2){finished=true;}else{question++;answer=null;}}))]]]);}
  @override Widget build(BuildContext context){final tabs=[('home',Icons.home_outlined,'خانه'),(teacher?'bank':'learn',teacher?Icons.schedule:Icons.menu_book_outlined,teacher?'بانک زمان':'یادگیری'),('hood',Icons.groups_outlined,'محله'),('classes',Icons.calendar_month_outlined,'کلاس‌ها'),('profile',Icons.person_outline,'من')];final pages=<String,Widget Function()>{'home':home,'match':match,'classes':classes,'location':location,'profile':profile,'bank':bank,'hood':hoodPage,'learn':learn,'game':game,'history':historyPage,'map':()=>NeedsMap(catalog:geo!,province:province,city:city)};return Scaffold(backgroundColor:const Color(0xffe9eee6),body:SafeArea(child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:460),child:Container(color:paper,child:Column(children:[Padding(padding:const EdgeInsets.fromLTRB(18,18,18,10),child:Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('به توان مردم ✦',style:TextStyle(fontSize:23,fontWeight:FontWeight.w900,color:forest)),caption('دانش از مردم، فرصت برای همه')])),if(signedIn)Flexible(child:TextButton(onPressed:()=>go('profile'),child:Text(roleName,textAlign:TextAlign.center)))])),Expanded(child:SingleChildScrollView(key:ValueKey(page),padding:const EdgeInsets.fromLTRB(18,0,18,20),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[if(signedIn&&!tabs.any((t)=>t.$1==page))TextButton.icon(onPressed:()=>go('home'),icon:const Icon(Icons.arrow_forward,size:17),label:const Text('بازگشت')), if(geoError.isNotEmpty)Column(children:[caption(geoError),primary('تلاش دوباره',(){setState(()=>geoError='');loadGeo();})])else if(!historyLoaded||geo==null)const Center(child:CircularProgressIndicator())else if(signedIn)(pages[page]??home)()else authPage(),const SizedBox(height:10),if(signedIn)Center(child:caption('پیش‌نمایش محلی · داده‌های نمونه'))]))),if(signedIn)Container(decoration:const BoxDecoration(color:Colors.white,border:Border(top:BorderSide(color:Color(0xffe4e9df)))),padding:const EdgeInsets.symmetric(vertical:9,horizontal:3),child:Row(children:tabs.map((t)=>Expanded(child:InkWell(borderRadius:BorderRadius.circular(12),onTap:()=>go(t.$1),child:Container(padding:const EdgeInsets.symmetric(vertical:7),decoration:BoxDecoration(color:page==t.$1?const Color(0xffe9f1e5):Colors.transparent,borderRadius:BorderRadius.circular(12)),child:Column(mainAxisSize:MainAxisSize.min,children:[Icon(t.$2,size:23,color:page==t.$1?leaf:muted),const SizedBox(height:4),Text(t.$3,maxLines:2,overflow:TextOverflow.ellipsis,textAlign:TextAlign.center,style:TextStyle(fontSize:10,color:page==t.$1?leaf:muted,fontWeight:page==t.$1?FontWeight.bold:FontWeight.normal))]))))).toList()))]))))));}
}
