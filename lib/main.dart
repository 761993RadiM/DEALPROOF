import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:signature/signature.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'contracts/work_contract_wizard.dart';

const supaUrl=String.fromEnvironment('SUPABASE_URL');
const supaKey=String.fromEnvironment('SUPABASE_ANON_KEY');
Future<void> main() async {
 WidgetsFlutterBinding.ensureInitialized();
 if(supaUrl.startsWith('https://')&&supaKey.isNotEmpty) await Supabase.initialize(url:supaUrl,anonKey:supaKey);
 runApp(const App());
}
class App extends StatelessWidget{
 const App({super.key});
 static const ink=Color(0xff142b3b),teal=Color(0xff087f80);
 @override Widget build(BuildContext context){
  final scheme=ColorScheme.fromSeed(seedColor:teal,brightness:Brightness.light,surface:Colors.white);
  return MaterialApp(title:'DEALPROOF',debugShowCheckedModeBanner:false,theme:ThemeData(
   useMaterial3:true,colorScheme:scheme,scaffoldBackgroundColor:const Color(0xfff3f6f7),
   appBarTheme:const AppBarTheme(backgroundColor:Color(0xfff3f6f7),foregroundColor:ink,elevation:0,titleTextStyle:TextStyle(color:ink,fontSize:20,fontWeight:FontWeight.w800)),
   cardTheme:CardThemeData(color:Colors.white,elevation:0,margin:EdgeInsets.zero,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(19),side:const BorderSide(color:Color(0xffe6ecee)))),
   inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:const Color(0xfff7f9fa),border:OutlineInputBorder(borderRadius:BorderRadius.circular(14)),enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:const BorderSide(color:Color(0xffdce5e7))),focusedBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:const BorderSide(color:teal,width:1.6))),
   filledButtonTheme:FilledButtonThemeData(style:FilledButton.styleFrom(backgroundColor:teal,foregroundColor:Colors.white,minimumSize:const Size(0,50),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14)))),
  ),home:supaUrl.startsWith('https://')&&supaKey.isNotEmpty?const Gate():const Scaffold(body:Center(child:Padding(padding:EdgeInsets.all(24),child:Text('DEALPROOF není připojený ke cloudu. Chybí nastavení Supabase.',textAlign:TextAlign.center)))));
 }
}
class Gate extends StatelessWidget{const Gate({super.key});@override Widget build(BuildContext c)=>StreamBuilder<AuthState>(stream:Supabase.instance.client.auth.onAuthStateChange,builder:(c,s)=>Supabase.instance.client.auth.currentSession==null?const LoginPage():const HomePage());}
class LoginPage extends StatefulWidget{const LoginPage({super.key});@override State<LoginPage> createState()=>_LoginState();}
class _LoginState extends State<LoginPage>{
 final key=GlobalKey<FormState>();final email=TextEditingController(),pass=TextEditingController(),name=TextEditingController();
 bool signup=false,busy=false,hide=true;String error='',info='';
 @override void dispose(){email.dispose();pass.dispose();name.dispose();super.dispose();}
 Future<void> submit()async{
  if(!key.currentState!.validate())return;setState((){busy=true;error='';info='';});
  try{final auth=Supabase.instance.client.auth;if(signup){
   final r=await auth.signUp(email:email.text.trim(),password:pass.text,emailRedirectTo:'dealproof://login-callback',data:{'full_name':name.text.trim()});
   if(r.session==null)info='Účet je vytvořený. Otevři potvrzovací e-mail a potom se přihlas.';
  }else{await auth.signInWithPassword(email:email.text.trim(),password:pass.text);try{await Supabase.instance.client.rpc('accept_agreement_invitations');}catch(_){}}
  }catch(e){error=e.toString().replaceFirst('Exception: ','');}
  if(mounted)setState(()=>busy=false);
 }
 Future<void> recover()async{
  final address=email.text.trim();if(!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(address)){setState(()=>error='Nejdřív zadej platný e-mail.');return;}
  setState((){busy=true;error='';info='';});try{await Supabase.instance.client.auth.resetPasswordForEmail(address,redirectTo:'dealproof://login-callback');info='Pokud je e-mail u účtu evidovaný, přijde na něj odkaz pro obnovu hesla.';}catch(e){error=e.toString();}if(mounted)setState(()=>busy=false);
 }
 @override Widget build(BuildContext c)=>Scaffold(body:SafeArea(child:Center(child:SingleChildScrollView(padding:const EdgeInsets.all(22),child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:460),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
  Container(padding:const EdgeInsets.all(25),decoration:BoxDecoration(borderRadius:BorderRadius.circular(25),gradient:const LinearGradient(colors:[Color(0xff102f43),Color(0xff087f80)],begin:Alignment.topLeft,end:Alignment.bottomRight)),child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   Icon(Icons.handshake_rounded,color:Colors.white,size:44),SizedBox(height:18),
   Text('DEALPROOF',style:TextStyle(color:Colors.white,fontSize:28,fontWeight:FontWeight.w900,letterSpacing:1.2)),
   SizedBox(height:7),Text('Dohody, kterým rozumí obě strany.',style:TextStyle(color:Colors.white,fontSize:15)),
   SizedBox(height:16),Text('SOUKROMÉ  •  PŘEHLEDNÉ  •  POD KONTROLOU',style:TextStyle(color:Color(0xffd8e9e9),fontSize:10,letterSpacing:.5))
  ])),
  const SizedBox(height:25),Text(signup?'Vytvoř si účet':'Vítej zpět',style:Theme.of(c).textTheme.headlineMedium),const SizedBox(height:6),
  Text(signup?'Založ účet a začni připravovat smlouvy.':'Přihlas se a pokračuj ve svých dohodách.'),const SizedBox(height:18),
  Form(key:key,child:Column(children:[
   if(signup)...[TextFormField(controller:name,decoration:const InputDecoration(labelText:'Jméno a příjmení',prefixIcon:Icon(Icons.person_outline)),validator:(v)=>signup&&(v==null||v.trim().isEmpty)?'Vyplň své jméno.':null),const SizedBox(height:12)],
   TextFormField(controller:email,keyboardType:TextInputType.emailAddress,decoration:const InputDecoration(labelText:'E-mail',prefixIcon:Icon(Icons.mail_outline)),validator:(v)=>v==null||!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())?'Zadej platný e-mail.':null),
   const SizedBox(height:12),TextFormField(controller:pass,obscureText:hide,decoration:InputDecoration(labelText:'Heslo',prefixIcon:const Icon(Icons.lock_outline),suffixIcon:IconButton(onPressed:()=>setState(()=>hide=!hide),icon:Icon(hide?Icons.visibility_outlined:Icons.visibility_off_outlined))),validator:(v)=>v==null||v.length<6?'Heslo musí mít alespoň 6 znaků.':null)
  ])),
  if(error.isNotEmpty)Padding(padding:const EdgeInsets.only(top:12),child:Text(error,style:const TextStyle(color:Color(0xffa52c2c)))),
  if(info.isNotEmpty)Padding(padding:const EdgeInsets.only(top:12),child:Text(info,style:const TextStyle(color:Color(0xff176c58)))),
  const SizedBox(height:17),FilledButton(onPressed:busy?null:submit,child:busy?const SizedBox(height:20,width:20,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white)):Text(signup?'Vytvořit účet':'Přihlásit se')),
  if(!signup)TextButton(onPressed:busy?null:recover,child:const Text('Zapomněl/a jsem heslo')),
  OutlinedButton(onPressed:busy?null:()=>setState((){signup=!signup;error='';info='';}),child:Text(signup?'Už mám účet – přihlásit se':'Ještě nemám účet – registrovat se')),
  const SizedBox(height:18),const Text('Vzor smlouvy není právním posudkem. Podpis prstem není automaticky kvalifikovaným elektronickým podpisem.',textAlign:TextAlign.center,style:TextStyle(fontSize:11,color:Color(0xff73838c)))
 ]))))));
}
class HomePage extends StatefulWidget{const HomePage({super.key});@override State<HomePage> createState()=>_HomeState();}
class _HomeState extends State<HomePage>{
 final db=Supabase.instance.client;final search=TextEditingController();List<Map<String,dynamic>> items=[];bool busy=true,joining=false;int tab=0;String filter='Vše';
 @override void initState(){super.initState();load();}
 @override void dispose(){search.dispose();super.dispose();}
 Future<void> load()async{if(mounted)setState(()=>busy=true);try{items=List<Map<String,dynamic>>.from(await db.from('agreements').select().order('created_at',ascending:false));}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Dohody se nepodařilo načíst: '+e.toString())));}if(mounted)setState(()=>busy=false);}
 Future<void> create()async{
  final draft=await Navigator.of(context).push<WorkContractDraft>(MaterialPageRoute(builder:(_)=>WorkContractWizard(initialEmail:db.auth.currentUser?.email??'')));
  if(draft==null||!mounted)return;try{final id=await db.rpc('create_work_agreement_with_invite',params:draft.toRpcParams());await load();if(!mounted)return;
   ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Smlouva byla uložena a pozvánka připravena.')));
   try{await SharePlus.instance.share(ShareParams(text:'Pozvánka do smlouvy v aplikaci DEALPROOF.\nPřihlas se e-mailem '+draft.inviteeEmail+'.\nID dohody: '+id.toString()));}catch(_){}
  }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Smlouvu se nepodařilo vytvořit: '+e.toString())));}
 }
 Future<void> join()async{if(joining)return;setState(()=>joining=true);try{final r=await db.rpc('accept_agreement_invitations');await load();final count=r is List?r.length:0;if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(count==0?'Pro tento e-mail jsme nenašli novou pozvánku.':'Připojeno dohod: '+count.toString())));}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}if(mounted)setState(()=>joining=false);}
 String status(dynamic s)=>switch((s??'').toString()){'draft'=>'Rozpracovaná','shared'=>'Čeká na podpis','accepted'=>'Podepsaná oběma','rejected'=>'Odmítnutá',_=>'Ve zpracování'};
 Color statusColor(dynamic s)=>switch((s??'').toString()){'accepted'=>const Color(0xff19724f),'shared'=>const Color(0xffa56713),'rejected'=>const Color(0xffa43c3c),_=>const Color(0xff5b6d78)};
 List<Map<String,dynamic>> get shown=>items.where((x){final q=search.text.trim().toLowerCase();final t=((x['title']??'').toString()+' '+(x['description']??'').toString()).toLowerCase();final s=x['status'];return(q.isEmpty||t.contains(q))&&(filter=='Vše'||(filter=='Čeká na podpis'&&s=='shared')||(filter=='Podepsané'&&s=='accepted')||(filter=='Rozpracované'&&s=='draft'));}).toList();
 Widget stat(String label,String value,IconData icon,Color color)=>Expanded(child:Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(16),border:Border.all(color:const Color(0xffe6ecee))),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(icon,color:color,size:19),const SizedBox(height:8),Text(value,style:const TextStyle(color:App.ink,fontSize:23,fontWeight:FontWeight.w900)),Text(label,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Color(0xff6c7d86),fontSize:10))])));
 Widget card(Map<String,dynamic> x){final col=statusColor(x['status']);final d=DateTime.tryParse((x['created_at']??'').toString())?.toLocal();final date=d==null?'':d.day.toString().padLeft(2,'0')+'.'+d.month.toString().padLeft(2,'0')+'.'+d.year.toString();return Card(child:InkWell(borderRadius:BorderRadius.circular(19),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>DealPage(deal:x))).then((_)=>load()),child:Padding(padding:const EdgeInsets.all(15),child:Row(children:[
  Container(width:46,height:46,decoration:BoxDecoration(color:const Color(0xffe9f4f3),borderRadius:BorderRadius.circular(14)),child:const Icon(Icons.description_outlined,color:App.teal)),
  const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   Text((x['title']??'Smlouva bez názvu').toString(),maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(color:App.ink,fontWeight:FontWeight.w800)),
   const SizedBox(height:7),Wrap(spacing:7,crossAxisAlignment:WrapCrossAlignment.center,children:[
    Container(padding:const EdgeInsets.symmetric(horizontal:8,vertical:5),decoration:BoxDecoration(color:col.withValues(alpha:.1),borderRadius:BorderRadius.circular(20)),child:Text(status(x['status']),style:TextStyle(color:col,fontSize:10,fontWeight:FontWeight.w700))),
    Text(date,style:const TextStyle(color:Color(0xff829099),fontSize:10))
   ])
  ])),const Icon(Icons.chevron_right,color:Color(0xff94a2a9))
 ]))));}
 Widget home()=>RefreshIndicator(onRefresh:load,child:ListView(physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.fromLTRB(17,10,17,28),children:[
  Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('PŘEHLED DOHOD',style:TextStyle(color:App.teal,letterSpacing:1.2,fontWeight:FontWeight.w800,fontSize:10)),const SizedBox(height:5),Text('Ahoj, '+((db.auth.currentUser?.email??'uživateli').split('@').first),style:const TextStyle(color:App.ink,fontSize:24,fontWeight:FontWeight.w900))])),IconButton.filledTonal(onPressed:load,icon:const Icon(Icons.refresh))]),
  const SizedBox(height:14),Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(borderRadius:BorderRadius.circular(23),gradient:const LinearGradient(colors:[Color(0xff102f43),Color(0xff087f80)],begin:Alignment.topLeft,end:Alignment.bottomRight)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   const Row(children:[Icon(Icons.verified_user_outlined,color:Colors.white),SizedBox(width:8),Text('DEALPROOF',style:TextStyle(color:Colors.white,letterSpacing:1.3,fontWeight:FontWeight.w900))]),
   const SizedBox(height:17),const Text('Důležité dohody.\nJasná pravidla.',style:TextStyle(color:Colors.white,fontSize:25,height:1.15,fontWeight:FontWeight.w900)),
   const SizedBox(height:8),const Text('Sepiš podmínky, sdílej je s druhou stranou a uchovej historii potvrzení i změn.',style:TextStyle(color:Color(0xffd8e9e9),height:1.4,fontSize:13)),
   const SizedBox(height:15),SizedBox(width:double.infinity,child:FilledButton.icon(style:FilledButton.styleFrom(backgroundColor:Colors.white,foregroundColor:App.ink),onPressed:create,icon:const Icon(Icons.add),label:const Text('Vytvořit novou smlouvu')))
  ])),
  const SizedBox(height:15),Row(children:[stat('Celkem',items.length.toString(),Icons.folder_open_outlined,App.teal),const SizedBox(width:8),stat('Čeká na podpis',items.where((x)=>x['status']=='shared').length.toString(),Icons.hourglass_top,const Color(0xffb7791f)),const SizedBox(width:8),stat('Podepsané',items.where((x)=>x['status']=='accepted').length.toString(),Icons.verified_outlined,const Color(0xff27815c))]),
  const SizedBox(height:22),const Text('Tvoje dohody',style:TextStyle(color:App.ink,fontSize:20,fontWeight:FontWeight.w900)),const SizedBox(height:10),
  TextField(controller:search,onChanged:(_)=>setState((){}),decoration:const InputDecoration(hintText:'Hledat podle názvu nebo obsahu',prefixIcon:Icon(Icons.search),isDense:true)),
  const SizedBox(height:8),SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:['Vše','Čeká na podpis','Podepsané','Rozpracované'].map((v)=>Padding(padding:const EdgeInsets.only(right:7),child:ChoiceChip(label:Text(v),selected:filter==v,onSelected:(_)=>setState(()=>filter=v),selectedColor:const Color(0xffd8eeee)))).toList())),
  const SizedBox(height:9),
  if(busy)const Padding(padding:EdgeInsets.all(25),child:Center(child:CircularProgressIndicator()))
  else if(shown.isEmpty)Container(padding:const EdgeInsets.all(22),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(19),border:Border.all(color:const Color(0xffe6ecee))),child:Column(children:[
   const Icon(Icons.description_outlined,size:40,color:Color(0xff8ba3a8)),const SizedBox(height:9),Text(items.isEmpty?'Zatím tu nemáš žádnou dohodu':'Nic jsme nenašli',style:const TextStyle(color:App.ink,fontWeight:FontWeight.w800)),
   const SizedBox(height:6),Text(items.isEmpty?'Vytvoř první smlouvu a pozvi druhou stranu ke kontrole a podpisu.':'Změň hledaný výraz nebo filtr.',textAlign:TextAlign.center,style:const TextStyle(color:Color(0xff71818a))),
   if(items.isEmpty)Padding(padding:const EdgeInsets.only(top:12),child:OutlinedButton.icon(onPressed:create,icon:const Icon(Icons.add),label:const Text('Začít novou smlouvu')))
  ]))else ...shown.map(card),
  const SizedBox(height:12),const Text('Podpis prstem je záznam potvrzení, nikoli automaticky kvalifikovaný elektronický podpis.',style:TextStyle(color:Color(0xff71818a),fontSize:11))
 ]));
 Widget account()=>ListView(padding:const EdgeInsets.all(20),children:[
  const Text('Účet',style:TextStyle(color:App.ink,fontSize:26,fontWeight:FontWeight.w900)),const SizedBox(height:16),
  Card(child:ListTile(leading:const CircleAvatar(backgroundColor:Color(0xffe3f1f0),child:Icon(Icons.person_outline,color:App.teal)),title:const Text('Přihlášený účet'),subtitle:Text(db.auth.currentUser?.email??'Neznámý e-mail'))),
  const SizedBox(height:12),Card(child:Column(children:[
   ListTile(leading:const Icon(Icons.mark_email_read_outlined,color:App.teal),title:const Text('Zkontrolovat pozvánky'),subtitle:const Text('Připojí dohody poslané na tento e-mail.'),trailing:joining?const SizedBox(width:20,height:20,child:CircularProgressIndicator(strokeWidth:2)):const Icon(Icons.chevron_right),onTap:joining?null:join),
   const Divider(height:1),ListTile(leading:const Icon(Icons.refresh,color:App.teal),title:const Text('Obnovit seznam dohod'),onTap:load),
   const Divider(height:1),ListTile(leading:const Icon(Icons.logout,color:Color(0xffa43c3c)),title:const Text('Odhlásit se'),onTap:()=>db.auth.signOut())
  ])),const SizedBox(height:20),const Text('DEALPROOF • Verze 0.3',textAlign:TextAlign.center,style:TextStyle(color:Color(0xff91a0a7),fontSize:11))
 ]);
 @override Widget build(BuildContext c)=>Scaffold(
  appBar:AppBar(title:const Row(children:[Icon(Icons.handshake_rounded,color:App.teal,size:24),SizedBox(width:9),Text('DEALPROOF')]),actions:[IconButton(tooltip:'Přijmout pozvánky',onPressed:joining?null:join,icon:const Icon(Icons.mark_email_read_outlined))]),
  body:tab==0?home():account(),
  bottomNavigationBar:NavigationBar(selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),backgroundColor:Colors.white,indicatorColor:const Color(0xffdcefed),destinations:const[
   NavigationDestination(icon:Icon(Icons.folder_outlined),selectedIcon:Icon(Icons.folder),label:'Dohody'),
   NavigationDestination(icon:Icon(Icons.person_outline),selectedIcon:Icon(Icons.person),label:'Účet')
  ])
 );
}
class DealPage extends StatefulWidget {const DealPage({super.key,required this.deal});final Map<String,dynamic> deal;@override State<DealPage> createState()=>_DealState();}
class _DealState extends State<DealPage>{
 final db=Supabase.instance.client;List<Map<String,dynamic>> signatures=[],amendments=[],lineItems=[];bool loading=true;
 String get id=>widget.deal['id'].toString();
 String get terms=>(widget.deal['title']??'').toString()+'\n'+(widget.deal['description']??'').toString()+'\n'+(widget.deal['currency']??'CZK').toString();
 String get hash=>(widget.deal['content_hash']??sha256.convert(utf8.encode(terms)).toString()).toString();
 @override void initState(){super.initState();refresh();}
 Future<void> refresh() async {try{signatures=List<Map<String,dynamic>>.from(await db.from('agreement_signatures').select().eq('agreement_id',id));lineItems=List<Map<String,dynamic>>.from(await db.from('agreement_items').select().eq('agreement_id',id).order('position').order('created_at'));amendments=List<Map<String,dynamic>>.from(await db.from('amendments').select().eq('agreement_id',id).order('created_at',ascending:false));}catch(_){}if(mounted)setState(()=>loading=false);}
 Future<void> invite() async {final rows=await db.from('agreement_participants').select('email').eq('agreement_id',id);final emails=(rows as List).where((x)=>x['email']!=null).map((x)=>x['email'].toString()).join(', ');await SharePlus.instance.share(ShareParams(text:'Dohoda DEALPROOF: '+(widget.deal['title']??'').toString()+'. Pozvaný e-mail: '+(emails.isEmpty?'není uveden':emails)+'. Přihlas se v aplikaci stejným e-mailem, pozvánka se přijme automaticky.'));}
 Future<void> sign() async {
  final name = TextEditingController();
  final pen = SignatureController(
    penStrokeWidth: 3,
    penColor: Colors.white,
    exportBackgroundColor: const Color(0xff202a2d),
  );
  var acceptedExactTerms = false;

  final ok = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) => AlertDialog(
        title: const Text('Potvrdit a podepsat dohodu'),
        content: SizedBox(
          width: 360,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Jméno a příjmení'),
                ),
                const SizedBox(height: 10),
                Container(
                  height: 150,
                  color: const Color(0xff202a2d),
                  child: Signature(
                    controller: pen,
                    backgroundColor: const Color(0xff202a2d),
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: pen.clear,
                    child: const Text('Vymazat podpis'),
                  ),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: acceptedExactTerms,
                  onChanged: (value) => setDialogState(
                    () => acceptedExactTerms = value ?? false,
                  ),
                  title: const Text(
                    'Přečetl/a jsem dohodu a souhlasím s jejím přesným zněním včetně položek a uvedené ceny.',
                  ),
                  subtitle: Text(
                    'SHA-256: ' + hash,
                    style: const TextStyle(fontSize: 10),
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                const Text(
                  'Potvrzení v aplikaci a podpis prstem nejsou automaticky kvalifikovaným elektronickým podpisem.',
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Zrušit'),
          ),
          FilledButton(
            onPressed: acceptedExactTerms
                ? () {
                    if (name.text.trim().isEmpty || pen.isEmpty) {
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        const SnackBar(content: Text('Doplň jméno a nakresli podpis.')),
                      );
                      return;
                    }
                    Navigator.pop(dialogContext, true);
                  }
                : null,
            child: const Text('Potvrdit znění a podepsat'),
          ),
        ],
      ),
    ),
  );

  if (ok == true) {
    try {
      if (name.text.trim().isEmpty || pen.isEmpty || !acceptedExactTerms) {
        throw Exception('Doplň jméno, podpis a výslovný souhlas s textem dohody.');
      }
      final png = await pen.toPngBytes();
      if (png == null) throw Exception('Podpis nelze zpracovat.');
      await db.from('agreement_signatures').insert({
        'agreement_id': id,
        'signer_id': db.auth.currentUser!.id,
        'signer_name': name.text.trim(),
        'signature_png_base64': base64Encode(png),
        'terms_hash': hash,
      });
      await refresh();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  name.dispose();
  pen.dispose();
 }
 Future<void> amend() async {
  final description = TextEditingController();
  final priceDelta = TextEditingController(text: '0');
  final dueDate = TextEditingController();
  final formKey = GlobalKey<FormState>();

  String? validateDate(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return null;
    final match = RegExp(r'^(\d{1,2})\.(\d{1,2})\.(\d{4})$').firstMatch(text);
    if (match == null) return 'Použij formát DD.MM.RRRR.';
    final day = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final year = int.parse(match.group(3)!);
    final date = DateTime(year, month, day);
    if (date.year != year || date.month != month || date.day != day) {
      return 'Zadej skutečné kalendářní datum.';
    }
    return null;
  }

  final ok = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Návrh dodatku'),
      content: SizedBox(
        width: 440,
        height: 340,
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: description,
                  minLines: 3,
                  maxLines: 5,
                  maxLength: 10000,
                  decoration: const InputDecoration(
                    labelText: 'Přesný popis změny / vícepráce',
                    helperText: 'Popiš rozsah, množství, materiál nebo důvod změny.',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Popis změny je povinný.'
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: priceDelta,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                  decoration: const InputDecoration(
                    labelText: 'Změna ceny v Kč (+ navýšení / − snížení)',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final parsed = double.tryParse((value ?? '').trim().replaceAll(',', '.'));
                    if (parsed == null || !parsed.isFinite) return 'Zadej platnou částku.';
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: dueDate,
                  decoration: const InputDecoration(
                    labelText: 'Nový termín dokončení (nepovinné)',
                    hintText: 'DD.MM.RRRR',
                    helperText: 'Nevyplňuj, pokud se termín nemění.',
                    border: OutlineInputBorder(),
                  ),
                  validator: validateDate,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Zrušit'),
        ),
        FilledButton(
          onPressed: () {
            if (formKey.currentState!.validate()) {
              Navigator.pop(dialogContext, true);
            }
          },
          child: const Text('Odeslat návrh'),
        ),
      ],
    ),
  );

  if (ok == true) {
    try {
      final parsedPrice = double.parse(priceDelta.text.trim().replaceAll(',', '.'));
      final dateText = dueDate.text.trim();
      String? isoDate;
      if (dateText.isNotEmpty) {
        final parts = dateText.split('.');
        isoDate = parts[2] + '-' + parts[1].padLeft(2, '0') + '-' + parts[0].padLeft(2, '0');
      }
      await db.from('amendments').insert({
        'agreement_id': id,
        'created_by': db.auth.currentUser!.id,
        'description': description.text.trim(),
        'price_delta': parsedPrice,
        'due_date': isoDate,
        'status': 'proposed',
      });
      await refresh();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Dodatek se nepodařilo odeslat: ' + e.toString())),
        );
      }
    }
  }

  description.dispose();
  priceDelta.dispose();
  dueDate.dispose();
 }
 Future<void> decide(Map<String,dynamic> x,bool accept) async {try{await db.from('amendment_signatures').insert({'amendment_id':x['id'],'user_id':db.auth.currentUser!.id,'decision':accept?'accepted':'rejected'});await refresh();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}}
 Future<void> exportPdf() async {
  try {
    final regularFont = await PdfGoogleFonts.notoSansRegular();
    final boldFont = await PdfGoogleFonts.notoSansBold();
    final document = pw.Document(
      title: (widget.deal['title'] ?? 'Dohoda DEALPROOF').toString(),
      author: 'DEALPROOF',
      subject: 'Dohoda a záznam potvrzení',
    );
    final content = (widget.deal['contract_text'] ??
            widget.deal['description'] ??
            'Text smlouvy není k dispozici.')
        .toString();
    final currency = (widget.deal['currency'] ?? 'CZK').toString();
    final widgets = <pw.Widget>[
      pw.Header(
        level: 0,
        child: pw.Text(
          'DEALPROOF — ${(widget.deal['title'] ?? 'Dohoda').toString()}',
          style: pw.TextStyle(font: boldFont, fontSize: 18),
        ),
      ),
      pw.Text('ID dohody: $id',
          style: pw.TextStyle(font: regularFont, fontSize: 8, color: PdfColors.grey700)),
      pw.SizedBox(height: 12),
      pw.Text(content, style: pw.TextStyle(font: regularFont, fontSize: 9.5, lineSpacing: 2)),
      pw.SizedBox(height: 18),
      pw.Header(level: 1, child: pw.Text('Položkový rozpočet', style: pw.TextStyle(font: boldFont))),
    ];

    if (lineItems.isEmpty) {
      widgets.add(pw.Text('K dohodě nejsou uloženy žádné samostatné položky.',
          style: pw.TextStyle(font: regularFont, fontSize: 9)));
    } else {
      for (var i = 0; i < lineItems.length; i++) {
        final item = lineItems[i];
        final quantity = (item['quantity'] as num?) ?? 1;
        final unitPrice = (item['unit_price'] as num?) ?? 0;
        final amount = quantity * unitPrice;
        widgets.add(pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 4),
          child: pw.Text(
            '${i + 1}. ${item['description']} — $quantity ${item['unit']} × $unitPrice $currency = ${amount.toStringAsFixed(2)} $currency',
            style: pw.TextStyle(font: regularFont, fontSize: 9),
          ),
        ));
      }
    }

    widgets.add(pw.SizedBox(height: 16));
    widgets.add(pw.Header(
      level: 1,
      child: pw.Text('Elektronické potvrzení v aplikaci', style: pw.TextStyle(font: boldFont)),
    ));
    widgets.add(pw.Text('Kontrolní otisk obsahu smlouvy a položek (SHA-256): $hash',
        style: pw.TextStyle(font: regularFont, fontSize: 8)));
    widgets.add(pw.SizedBox(height: 8));

    if (signatures.isEmpty) {
      widgets.add(pw.Text('K této dohodě zatím není uložen žádný podpis.',
          style: pw.TextStyle(font: regularFont, fontSize: 9)));
    } else {
      for (final signature in signatures) {
        final signerName = (signature['signer_name'] ?? 'Podepisující').toString();
        final signedAtRaw = signature['signed_at']?.toString() ?? '';
        final signedAt = DateTime.tryParse(signedAtRaw)?.toLocal();
        final signedAtText = signedAt == null
            ? signedAtRaw
            : '${signedAt.day.toString().padLeft(2, '0')}.${signedAt.month.toString().padLeft(2, '0')}.${signedAt.year} ${signedAt.hour.toString().padLeft(2, '0')}:${signedAt.minute.toString().padLeft(2, '0')}';
        widgets.add(pw.Container(
          margin: const pw.EdgeInsets.only(bottom: 12),
          padding: const pw.EdgeInsets.all(8),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey400, width: 0.5),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(signerName, style: pw.TextStyle(font: boldFont, fontSize: 10)),
              pw.Text('Potvrzeno: $signedAtText',
                  style: pw.TextStyle(font: regularFont, fontSize: 8)),
              if ((signature['signature_png_base64'] ?? '').toString().isNotEmpty)
                pw.Padding(
                  padding: const pw.EdgeInsets.only(top: 5),
                  child: pw.Image(
                    pw.MemoryImage(base64Decode(signature['signature_png_base64'].toString())),
                    height: 42,
                    fit: pw.BoxFit.contain,
                  ),
                ),
            ],
          ),
        ));
      }
    }

    widgets.add(pw.SizedBox(height: 18));
    widgets.add(pw.Header(
      level: 1,
      child: pw.Text('Historie dodatků a změn', style: pw.TextStyle(font: boldFont)),
    ));

    if (amendments.isEmpty) {
      widgets.add(pw.Text('K této dohodě nebyl vytvořen žádný dodatek.',
          style: pw.TextStyle(font: regularFont, fontSize: 9)));
    } else {
      final amendmentIds = amendments.map((item) => item['id'].toString()).toList();
      final amendmentSignatures = await db
          .from('amendment_signatures')
          .select()
          .inFilter('amendment_id', amendmentIds);

      for (var i = 0; i < amendments.length; i++) {
        final amendment = amendments[i];
        final amendmentId = amendment['id'].toString();
        final status = (amendment['status'] ?? 'unknown').toString();
        final statusLabel = switch (status) {
          'proposed' => 'Čeká na potvrzení druhé strany',
          'accepted' => 'Potvrzeno oběma stranami',
          'rejected' => 'Odmítnuto',
          'draft' => 'Rozpracováno',
          _ => status,
        };
        final delta = (amendment['price_delta'] as num?) ?? 0;
        final dateRaw = amendment['due_date']?.toString();
        final createdRaw = amendment['created_at']?.toString() ?? '';
        final createdAt = DateTime.tryParse(createdRaw)?.toLocal();
        final createdText = createdAt == null
            ? createdRaw
            : '${createdAt.day.toString().padLeft(2, '0')}.${createdAt.month.toString().padLeft(2, '0')}.${createdAt.year} ${createdAt.hour.toString().padLeft(2, '0')}:${createdAt.minute.toString().padLeft(2, '0')}';
        widgets.add(pw.Container(
          margin: const pw.EdgeInsets.only(bottom: 10),
          padding: const pw.EdgeInsets.all(9),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey400, width: 0.5),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Dodatek ${i + 1} — $statusLabel',
                  style: pw.TextStyle(font: boldFont, fontSize: 10)),
              pw.SizedBox(height: 4),
              pw.Text((amendment['description'] ?? '').toString(),
                  style: pw.TextStyle(font: regularFont, fontSize: 9)),
              pw.SizedBox(height: 4),
              pw.Text(
                'Změna ceny: ${delta >= 0 ? '+' : ''}${delta.toStringAsFixed(2)} $currency',
                style: pw.TextStyle(font: regularFont, fontSize: 9),
              ),
              pw.Text(
                dateRaw == null ? 'Termín dokončení beze změny' : 'Nový termín dokončení: $dateRaw',
                style: pw.TextStyle(font: regularFont, fontSize: 9),
              ),
              pw.Text('Navrženo: $createdText',
                  style: pw.TextStyle(font: regularFont, fontSize: 8, color: PdfColors.grey700)),
              ...((amendmentSignatures as List)
                  .where((signature) => signature['amendment_id'].toString() == amendmentId)
                  .map((signature) {
                final signedAtRaw = signature['signed_at']?.toString() ?? '';
                final signedAt = DateTime.tryParse(signedAtRaw)?.toLocal();
                final signedAtText = signedAt == null
                    ? signedAtRaw
                    : '${signedAt.day.toString().padLeft(2, '0')}.${signedAt.month.toString().padLeft(2, '0')}.${signedAt.year} ${signedAt.hour.toString().padLeft(2, '0')}:${signedAt.minute.toString().padLeft(2, '0')}';
                return pw.Text(
                  'Rozhodnutí uživatele ${signature['user_id']}: ${signature['decision']} — $signedAtText',
                  style: pw.TextStyle(font: regularFont, fontSize: 8),
                );
              })),
            ],
          ),
        ));
      }
    }

    widgets.add(pw.SizedBox(height: 10));
    widgets.add(pw.Text(
      'Poznámka: Tento dokument je exportem obsahu a záznamů uložených v aplikaci DEALPROOF. Potvrzení prstem ani tento export samy o sobě nepředstavují kvalifikovaný elektronický podpis.',
      style: pw.TextStyle(font: regularFont, fontSize: 8, color: PdfColors.grey700),
    ));

    document.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(38, 36, 38, 42),
      theme: pw.ThemeData.withFont(base: regularFont, bold: boldFont),
      footer: (context) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text('Strana ${context.pageNumber} / ${context.pagesCount}',
            style: pw.TextStyle(font: regularFont, fontSize: 8, color: PdfColors.grey600)),
      ),
      build: (context) => widgets,
    ));

    final safeId = id.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '');
    await Printing.sharePdf(
      bytes: await document.save(),
      filename: 'DEALPROOF-${safeId.isEmpty ? 'dohoda' : safeId}.pdf',
    );
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF se nepodařilo připravit: $e')),
      );
    }
  }
 }
 Widget section(String title,Widget child)=>Container(margin:const EdgeInsets.only(bottom:12),padding:const EdgeInsets.all(15),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(18),border:Border.all(color:const Color(0xffe6ecee))),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(color:App.ink,fontWeight:FontWeight.w800,fontSize:16)),const SizedBox(height:10),child]));
 @override Widget build(BuildContext c){final me=db.auth.currentUser!.id;return Scaffold(appBar:AppBar(title:const Text('Dohoda'),actions:[IconButton(tooltip:'Exportovat do PDF',onPressed:exportPdf,icon:const Icon(Icons.picture_as_pdf)),IconButton(tooltip:'Sdílet pozvánku',onPressed:invite,icon:const Icon(Icons.share_outlined))]),floatingActionButton:FloatingActionButton.extended(onPressed:amend,icon:const Icon(Icons.edit_note),label:const Text('Dodatek')),body:ListView(padding:const EdgeInsets.all(14),children:[
 Text(widget.deal['title']??'',style:const TextStyle(fontSize:23,fontWeight:FontWeight.bold)),
 section('Text smlouvy',Text((widget.deal['contract_text']??widget.deal['description']??'').toString()+'\nStav: '+(widget.deal['status']??'').toString()+'\nMěna: '+(widget.deal['currency']??'CZK').toString())),
 section('Položky dohody',Column(children:[if(lineItems.isEmpty)const Text('Bez položek.'),...lineItems.map((it)=>ListTile(title:Text(it['description']??''),subtitle:Text((it['quantity']??1).toString()+' '+(it['unit']??'ks')+' × '+(it['unit_price']??0).toString()+' '+(widget.deal['currency']??'CZK').toString())))])),
 section('Podpisy ('+signatures.length.toString()+'/2)',Column(children:[if(loading)const LinearProgressIndicator(),...signatures.map((s)=>ListTile(title:Text(s['signer_name']??''),subtitle:Text('Podepsáno: '+s['signed_at'].toString()))),if(signatures.isEmpty)const Text('Zatím nikdo nepodepsal.'),if(!signatures.any((s)=>s['signer_id']==me))FilledButton.icon(onPressed:sign,icon:const Icon(Icons.draw),label:const Text('Zkontrolovat a podepsat'))])),
 section('Dodatky – původní dohoda se nepřepisuje',Column(children:[if(amendments.isEmpty)const Text('Zatím žádné dodatky.'),...amendments.map((x){final mine=x['created_by']==me;final pending=x['status']=='proposed';return ListTile(title:Text(x['description']),subtitle:Text('Změna ceny: '+(x['price_delta']??0).toString()+' Kč • '+(x['due_date']==null?'Termín beze změny':'Nový termín: '+x['due_date'].toString())+' • '+x['status'].toString()),trailing:pending&&!mine?Wrap(children:[IconButton(onPressed:()=>decide(x,true),icon:const Icon(Icons.check,color:Colors.green)),IconButton(onPressed:()=>decide(x,false),icon:const Icon(Icons.close,color:Colors.red))]):null);})])),
 ]));}
}
