import 'package:flutter/material.dart';
import 'geo_catalog.dart';

class NeedsMap extends StatefulWidget {
  final GeoCatalog catalog;
  final String province,city;
  const NeedsMap({super.key,required this.catalog,required this.province,required this.city});
  @override State<NeedsMap> createState()=>_NeedsMapState();
}
class _NeedsMapState extends State<NeedsMap> {
  String region='2', hood='';
  int filter=0;
  static const subjects=['همه درس‌ها','ریاضی','علوم','انگلیسی'];
  String fa(Object n)=>n.toString().replaceAllMapped(RegExp(r'[0-9]'),(m)=>'۰۱۲۳۴۵۶۷۸۹'[int.parse(m[0]!)]);
  @override Widget build(BuildContext context){
    final list=widget.catalog.tehranRegions[region]??[];
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('نقشه نیازهای آموزشی',style:TextStyle(fontSize:23,fontWeight:FontWeight.w800,color:Color(0xff153f32))),
      const SizedBox(height:8),Text('محدوده حساب: ${widget.province}، ${widget.city}'),
      const SizedBox(height:8),const Text('فعلاً فهرست محله‌ها برای مناطق ۱ تا ۶ تهران موجود است. مرزها و آمار واقعی نیاز آموزشی در اختیار سامانه نیست.'),
      const SizedBox(height:16),const Text('نمای شماتیک مناطق تهران',style:TextStyle(fontSize:17,fontWeight:FontWeight.bold)),const SizedBox(height:8),
      GridView.count(crossAxisCount:MediaQuery.sizeOf(context).width<350||MediaQuery.textScalerOf(context).scale(14)>20?2:3,shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisSpacing:8,mainAxisSpacing:8,mainAxisExtent:MediaQuery.textScalerOf(context).scale(65)+14,children:[for(var i=1;i<=6;i++)Material(color:region=='$i'?const Color(0xff153f32):const Color(0xffdcebc4),borderRadius:BorderRadius.circular(15),child:InkWell(borderRadius:BorderRadius.circular(15),onTap:()=>setState((){region='$i';hood='';}),child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[Text('منطقه ${fa(i)}',style:TextStyle(fontWeight:FontWeight.bold,color:region=='$i'?Colors.white:const Color(0xff153f32))),Text('${fa(widget.catalog.tehranRegions['$i']?.length??0)} محله',style:TextStyle(fontSize:11,color:region=='$i'?Colors.white:const Color(0xff153f32)))])))]),
      const SizedBox(height:16),DropdownButtonFormField<int>(value:filter,isExpanded:true,decoration:const InputDecoration(labelText:'فیلتر درس'),items:List.generate(subjects.length,(i)=>DropdownMenuItem(value:i,child:Text(subjects[i]))),onChanged:(v){if(v!=null)setState(()=>filter=v);}),
      const SizedBox(height:12),DropdownButtonFormField<String>(key:ValueKey(region),value:hood.isEmpty?null:hood,isExpanded:true,decoration:const InputDecoration(labelText:'انتخاب محله'),items:list.map((n)=>DropdownMenuItem(value:n,child:Text(n))).toList(),onChanged:(v){if(v!=null)setState(()=>hood=v);}),
      const SizedBox(height:14),Container(width:double.infinity,padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(16)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(hood.isEmpty?'منطقه ${fa(region)}':hood,style:const TextStyle(fontSize:17,fontWeight:FontWeight.bold)),const SizedBox(height:8),Text('درس: ${subjects[filter]}'),const SizedBox(height:6),const Text('آمار نیاز آموزشی هنوز ثبت نشده است.',style:TextStyle(color:Color(0xff64776b))),const SizedBox(height:8),Text('${fa(list.length)} محله در فهرست این منطقه')]))
    ]);
  }
}
