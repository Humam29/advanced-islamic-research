import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdfx/pdfx.dart';
import 'package:sqflite/sqflite.dart';

class PdfStore {
 static late Database db;
 static void attach(Database d){db=d;}
 static Future<List<Map<String,Object?>>> list() => db.query('pdf_documents',orderBy:'id DESC');
 static Future<void> importFile(String path) async {
  final dir=await getApplicationDocumentsDirectory();
  final folder=Directory(p.join(dir.path,'airs_pdfs')); await folder.create(recursive:true);
  final file=await File(path).copy(p.join(folder.path,'${DateTime.now().microsecondsSinceEpoch}_${p.basename(path)}'));
  await db.insert('pdf_documents',{'title':p.basenameWithoutExtension(path),'path':file.path,'last_page':1});
 }
 static Future<void> mark(int id,int page) async {
  final rows=await db.query('pdf_bookmarks',where:'document_id=? AND page=?',whereArgs:[id,page]);
  if(rows.isEmpty){await db.insert('pdf_bookmarks',{'document_id':id,'page':page});}
  else{await db.delete('pdf_bookmarks',where:'document_id=? AND page=?',whereArgs:[id,page]);}
 }
}
class PdfShelfPage extends StatefulWidget {const PdfShelfPage({super.key});@override State<PdfShelfPage> createState()=>_PdfShelfPageState();}
class _PdfShelfPageState extends State<PdfShelfPage>{
 Future<void> pick() async {final f=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['pdf']);if(f?.files.single.path==null)return;try{await PdfStore.importFile(f!.files.single.path!);if(mounted)setState((){});}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Impor gagal: $e')));}}
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Dokumen PDF'),actions:[IconButton(onPressed:pick,icon:const Icon(Icons.file_upload_outlined))]),floatingActionButton:FloatingActionButton(onPressed:pick,child:const Icon(Icons.add)),body:FutureBuilder<List<Map<String,Object?>>>(future:PdfStore.list(),builder:(c,s){final rows=s.data??[];if(rows.isEmpty)return const Center(child:Text('Belum ada PDF'));return ListView(children:rows.map((r)=>Card(child:ListTile(leading:const Icon(Icons.picture_as_pdf),title:Text(r['title'] as String),subtitle:Text('Halaman terakhir: ${r['last_page']}'),onTap:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>PdfReaderPage(doc:r))).then((_)=>setState((){}))))).toList());}));
}
class PdfReaderPage extends StatefulWidget {final Map<String,Object?> doc;const PdfReaderPage({super.key,required this.doc});@override State<PdfReaderPage> createState()=>_PdfReaderPageState();}
class _PdfReaderPageState extends State<PdfReaderPage>{
 late PdfControllerPinch controller;int page=1,total=0;int get id=>docId;
 int get docId=>widget.doc['id'] as int;
 @override void initState(){super.initState();page=widget.doc['last_page'] as int? ?? 1;controller=PdfControllerPinch(document:PdfDocument.openFile(widget.doc['path'] as String),initialPage:page);}
 @override void dispose(){PdfStore.db.update('pdf_documents',{'last_page':page},where:'id=?',whereArgs:[id]);controller.dispose();super.dispose();}
 Future<void> toggle()async{await PdfStore.mark(id,page);if(mounted)setState((){});}
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:Text(widget.doc['title'] as String),actions:[IconButton(onPressed:toggle,icon:const Icon(Icons.bookmark_add_outlined)),PopupMenuButton<int>(onSelected:(v)=>controller.jumpToPage(v),itemBuilder:(_)=>[const PopupMenuItem(value:1,child:Text('Halaman 1'))])]),body:Column(children:[Padding(padding:const EdgeInsets.all(8),child:Text('HALAMAN $page ${total>0?'/ $total':''}')),Expanded(child:PdfViewPinch(controller:controller,onDocumentLoaded:(d)=>setState(()=>total=d.pagesCount),onPageChanged:(v){page=v;PdfStore.db.update('pdf_documents',{'last_page':v},where:'id=?',whereArgs:[id]);setState((){});} ))]));
}
