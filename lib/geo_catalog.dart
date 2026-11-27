import 'dart:convert';
import 'package:flutter/services.dart';

class GeoCatalog {
  final Map<String,List<String>> provinces, tehranRegions;
  final bool complete;
  final int cityCount;
  GeoCatalog(this.provinces,this.tehranRegions,this.complete,this.cityCount);
  static Map<String,List<String>> lists(dynamic v) => (v as Map).map((k,v)=>MapEntry(k.toString(),List<String>.from(v as List)));
  static Future<GeoCatalog> load() async {
    final j=jsonDecode(await rootBundle.loadString('assets/geo/catalog.json')) as Map;
    return GeoCatalog(lists(j['provinces']),lists(j['tehranRegions']),j['complete']==true,j['cityCount'] as int);
  }
  bool isTehran(String province,String city)=>province=='تهران'&&city=='تهران';
  List<String> cities(String province)=>provinces[province]??[];
  List<String> regions(String province,String city)=>isTehran(province,city)?tehranRegions.keys.toList():['نامشخص'];
  List<String> neighborhoods(String province,String city,String region)=>isTehran(province,city)?tehranRegions[region]??[]:[];
}
