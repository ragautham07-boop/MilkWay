<<<<<<< HEAD
﻿// MilkWay customer UI: responsive Android + Web, Firebase-backed.
// Required: firebase_core, firebase_auth, cloud_firestore, cloud_functions,
// local_auth, url_launcher. Run `flutterfire configure` to create firebase_options.dart.
import 'dart:convert';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'firebase_options.dart';

const green=Color(0xFF087B42), cream=Color(0xFFFBF7EE), ink=Color(0xFF1E293B), gold=Color(0xFFD5A34D);
final auth=FirebaseAuth.instance, db=FirebaseFirestore.instance, functions=FirebaseFunctions.instance;
String dateKey(DateTime d)=>'${d.year}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
Future<dynamic> invoke(String name,Map<String,dynamic> args)async=>(await functions.httpsCallable(name).call(args)).data;
void msg(BuildContext c,Object s){if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text('$s')));}
Future<void> main()async{WidgetsFlutterBinding.ensureInitialized();await Firebase.initializeApp(options:DefaultFirebaseOptions.currentPlatform);runApp(const MilkWayApp());}
class MilkWayApp extends StatelessWidget{const MilkWayApp({super.key});@override Widget build(BuildContext c)=>MaterialApp(title:'MilkWay',debugShowCheckedModeBanner:false,theme:ThemeData(useMaterial3:true,colorSchemeSeed:green,scaffoldBackgroundColor:cream,appBarTheme:const AppBarTheme(backgroundColor:cream,foregroundColor:ink)),home:const Gate());}
class Gate extends StatelessWidget{const Gate({super.key});@override Widget build(BuildContext c)=>StreamBuilder<User?>(stream:auth.authStateChanges(),builder:(c,s){if(s.connectionState==ConnectionState.waiting)return const Waiting();if(!s.hasData)return const WelcomeScreen();return StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:db.collection('users').doc(s.data!.uid).snapshots(),builder:(c,p){if(!p.hasData)return const Waiting();final u=p.data!.data();if(u==null)return const StateMessage('Account profile not found.');if(u['role']=='customer')return CustomerShell(uid:s.data!.uid,approved:u['approved']==true);if(u['role']=='admin'&&u['approved']==true)return const RoleDashboard(role:'admin');if(u['role']=='staff'&&u['approved']==true)return const RoleDashboard(role:'staff');return const StateMessage('Awaiting Admin approval.',logout:true);});});}
class Waiting extends StatelessWidget{const Waiting({super.key});@override Widget build(BuildContext c)=>const Scaffold(body:Center(child:CircularProgressIndicator()));}
class StateMessage extends StatelessWidget{final String text;final bool logout;const StateMessage(this.text,{super.key,this.logout=false});@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('MilkWay')),body:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[Text(text),if(logout)TextButton(onPressed:auth.signOut,child:const Text('Sign out'))])));}
class Brand extends StatelessWidget{final bool large;const Brand({super.key,this.large=false});@override Widget build(BuildContext c)=>Row(mainAxisSize:MainAxisSize.min,children:[Icon(Icons.local_drink,color:green,size:large?42:26),const SizedBox(width:7),Text('MilkWay',style:TextStyle(fontSize:large?30:20,fontWeight:FontWeight.w900,color:green))]);}
class Panel extends StatelessWidget{final Widget child;const Panel({super.key,required this.child});@override Widget build(BuildContext c)=>Container(padding:const EdgeInsets.all(18),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(17),border:Border.all(color:const Color(0xFFE5DAC2))),child:child);}

// Entry screen shown before all three separate role login forms.
class WelcomeScreen extends StatelessWidget {
 const WelcomeScreen({super.key});
 @override Widget build(BuildContext context){
  final wide=MediaQuery.sizeOf(context).width>=760;
  Widget actions=Panel(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   const Center(child:Brand(large:true)),const SizedBox(height:22),
   Text('Choose how to sign in',textAlign:TextAlign.center,style:Theme.of(context).textTheme.titleLarge),const SizedBox(height:14),
   _role(context,'Admin Login',Icons.admin_panel_settings_outlined,'admin'),
   _role(context,'Delivery Staff Login',Icons.delivery_dining_outlined,'staff'),
   _role(context,'Customer Login',Icons.people_outline,'customer'),
   const SizedBox(height:12),TextButton(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const AuthScreen(role:'customer',startRegistration:true))),child:const Text('New Customer? Register')),
  ]));
  return Scaffold(body:Center(child:SingleChildScrollView(padding:const EdgeInsets.all(20),child:ConstrainedBox(constraints:BoxConstraints(maxWidth:wide?950:430),child:wide?Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Brand(large:true),const SizedBox(height:25),Text('Fresh milk delivered\nto your home',style:Theme.of(context).textTheme.headlineLarge?.copyWith(color:green,fontWeight:FontWeight.bold)),const SizedBox(height:14),const Text('One platform for customers, delivery staff and administrators.') ])),const SizedBox(width:50),Expanded(child:actions)]):actions))));
 }
 Widget _role(BuildContext c,String title,IconData icon,String role)=>Padding(padding:const EdgeInsets.only(bottom:10),child:OutlinedButton.icon(onPressed:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>AuthScreen(role:role))),icon:Icon(icon),label:Padding(padding:const EdgeInsets.symmetric(vertical:14),child:Text(title))));
}
// Role-specific landing pages. Extend these with the complete Admin and Staff modules.
// Admin and Delivery Staff modules share the same Firebase project as Customers.
class RoleDashboard extends StatefulWidget {
  final String role;
  const RoleDashboard({super.key,required this.role});
  @override State<RoleDashboard> createState()=>_RoleDashboardState();
}
class _RoleDashboardState extends State<RoleDashboard>{
  int tab=0;
  @override Widget build(BuildContext context){
    final isAdmin=widget.role=='admin';
    final labels=isAdmin?['Dashboard','Customers','Staff','Routes','More']:['Dashboard','Route','Deliveries','Calendar','More'];
    final icons=isAdmin?[Icons.dashboard_outlined,Icons.people_outline,Icons.badge_outlined,Icons.route_outlined,Icons.more_horiz]:[Icons.dashboard_outlined,Icons.route_outlined,Icons.local_shipping_outlined,Icons.calendar_month_outlined,Icons.more_horiz];
    final wide=MediaQuery.sizeOf(context).width>=760;
    final body=isAdmin?switch(tab){
      0=>const AdminOverview(),1=>const AdminCustomers(),2=>const AdminStaff(),3=>const AdminRoutes(),_=>const AdminMore()
    }:switch(tab){
      0=>const StaffOverview(),1=>const StaffRoute(),2=>const StaffDeliveries(),3=>const StaffCalendar(),_=>const StaffMore()
    };
    return Scaffold(appBar:AppBar(title:Brand(),actions:[IconButton(tooltip:'Sign out',onPressed:auth.signOut,icon:const Icon(Icons.logout))]),
      body:Row(children:[if(wide)NavigationRail(selectedIndex:tab,onDestinationSelected:(i)=>setState(()=>tab=i),labelType:NavigationRailLabelType.all,destinations:List.generate(labels.length,(i)=>NavigationRailDestination(icon:Icon(icons[i]),label:Text(labels[i])))),Expanded(child:Center(child:ConstrainedBox(constraints:BoxConstraints(maxWidth:wide?1100:650),child:body)))]),
      bottomNavigationBar:wide?null:NavigationBar(selectedIndex:tab,onDestinationSelected:(i)=>setState(()=>tab=i),destinations:List.generate(labels.length,(i)=>NavigationDestination(icon:Icon(icons[i]),label:labels[i]))));
  }
}
class PageHeader extends StatelessWidget{final String title,subtitle;const PageHeader(this.title,this.subtitle,{super.key});@override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.only(bottom:15),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight:FontWeight.bold)),Text(subtitle,style:const TextStyle(color:Colors.black54))]));}
class AdminOverview extends StatelessWidget {
 const AdminOverview({super.key});
 @override Widget build(BuildContext context)=>ListView(padding:const EdgeInsets.all(18),children:[
  const PageHeader('Admin Dashboard','Live customer, staff and delivery status'),
  _count('Customers','customers'),_count('Delivery staff','users',role:'staff'),_count('Delivery records','deliveries'),
  const SizedBox(height:16),Text('New customer registrations',style:Theme.of(context).textTheme.titleLarge),
  StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('customers').where('approved',isEqualTo:false).snapshots(),builder:(context,s){if(s.hasError)return Text('${s.error}');if(!s.hasData)return const LinearProgressIndicator();if(s.data!.docs.isEmpty)return const ListTile(title:Text('No pending registrations'));return Column(children:s.data!.docs.take(15).map((d)=>Card(child:ListTile(title:Text('${d.data()['name']??'Customer'}'),subtitle:Text('${d.data()['customerId']??d.id} - Pending approval'),trailing:TextButton(onPressed:()=>showDialog<void>(context:context,builder:(_)=>AdminCustomerEditor(id:d.id,data:d.data())),child:const Text('Review'))))).toList());}),
  const SizedBox(height:16),Text('Confirmed delivery notifications',style:Theme.of(context).textTheme.titleLarge),
  StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('deliveries').where('status',isEqualTo:'delivered').snapshots(),builder:(context,s){
   if(s.hasError)return Text('${s.error}');
   if(!s.hasData)return const LinearProgressIndicator();
   if(s.data!.docs.isEmpty)return const ListTile(title:Text('No verified deliveries yet'));
   return Column(children:s.data!.docs.take(15).map((d)=>Card(child:ListTile(leading:const Icon(Icons.verified,color:green),title:const Text('Delivery successfully completed'),subtitle:Text('Customer ${d.data()['customerId']} - ${d.data()['date']} - ${d.data()['slot']} - Token verified')))).toList());
  }),
  const SizedBox(height:16),Text('Not Received reports',style:Theme.of(context).textTheme.titleLarge),
  StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('deliveries').where('status',isEqualTo:'not_received').snapshots(),builder:(context,s){if(s.hasError)return Text('${s.error}');if(!s.hasData)return const LinearProgressIndicator();if(s.data!.docs.isEmpty)return const ListTile(title:Text('No open reports'));return Column(children:s.data!.docs.take(15).map((d)=>Card(child:ListTile(leading:const Icon(Icons.warning_amber,color:Colors.orange),title:Text('${d.data()['date']} - ${d.data()['slot']}'),subtitle:Text('Customer ${d.data()['customerId']} - Admin review required')))).toList());}),
 ]);
 Widget _count(String title,String collection,{String? role})=>StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:role==null?db.collection(collection).snapshots():db.collection(collection).where('role',isEqualTo:role).snapshots(),builder:(c,s)=>Card(child:ListTile(title:Text(title),trailing:Text('${s.data?.docs.length??'...'}',style:Theme.of(c).textTheme.titleLarge))));
}
class AdminCustomers extends StatelessWidget{const AdminCustomers({super.key});@override Widget build(BuildContext c)=>StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('customers').snapshots(),builder:(c,s){if(s.hasError)return Center(child:Text('${s.error}'));if(!s.hasData)return const Waiting();return ListView(padding:const EdgeInsets.all(18),children:[const PageHeader('Customers','Review, approve, edit and assign'),...s.data!.docs.map((d){final x=d.data();return Card(child:ListTile(title:Text('${x['name']??'Customer'} • ${x['customerId']??d.id}'),subtitle:Text('${x['address']??''}\n${x['quantity']??0} L • ${x['approved']==true?'Approved':'Pending approval'}'),isThreeLine:true,trailing:const Icon(Icons.edit_outlined),onTap:()=>showDialog<void>(context:c,builder:(_)=>AdminCustomerEditor(id:d.id,data:x))));})]);});}
class AdminCustomerEditor extends StatefulWidget{final String id;final Map<String,dynamic> data;const AdminCustomerEditor({super.key,required this.id,required this.data});@override State<AdminCustomerEditor> createState()=>_AdminCustomerEditorState();}
class _AdminCustomerEditorState extends State<AdminCustomerEditor>{late final address=TextEditingController(text:'${widget.data['address']??''}'),quantity=TextEditingController(text:'${widget.data['quantity']??1}');String? staffId;bool busy=false;
 @override void initState(){super.initState();staffId=widget.data['staffId'] as String?;}
 @override void dispose(){address.dispose();quantity.dispose();super.dispose();}
 @override Widget build(BuildContext c)=>AlertDialog(title:Text('Customer: ${widget.data['name']??''}'),content:SizedBox(width:380,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:address,decoration:const InputDecoration(labelText:'Delivery address')),TextField(controller:quantity,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Daily litres')),StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('users').where('role',isEqualTo:'staff').where('approved',isEqualTo:true).snapshots(),builder:(c,s){final staff=s.data?.docs??[];return DropdownButtonFormField<String>(value:staff.any((x)=>x.id==staffId)?staffId:null,decoration:const InputDecoration(labelText:'Assigned staff'),items:[const DropdownMenuItem(value:'',child:Text('Unassigned')),...staff.map((d)=>DropdownMenuItem(value:d.id,child:Text('${d.data()['name']??d.id}')))],onChanged:(v)=>setState(()=>staffId=v));})]))),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),FilledButton(onPressed:busy?null:()async{setState(()=>busy=true);try{final q=double.parse(quantity.text);if(q<=0||address.text.trim().isEmpty)throw Exception('Enter valid address and litres.');await invoke('approveCustomer',{'customerId':widget.id,'address':address.text.trim(),'quantity':q,'staffId':staffId==''?null:staffId});if(c.mounted)Navigator.pop(c);}catch(e){if(c.mounted)msg(c,e);}if(mounted)setState(()=>busy=false);},child:const Text('Approve / Save'))]);}
class AdminStaff extends StatelessWidget{const AdminStaff({super.key});@override Widget build(BuildContext c)=>StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('users').where('role',isEqualTo:'staff').snapshots(),builder:(c,s){if(!s.hasData)return const Waiting();return ListView(padding:const EdgeInsets.all(18),children:[const PageHeader('Delivery Staff','Licence review and account approval'),...s.data!.docs.map((d){final x=d.data();return Card(child:ListTile(title:Text('${x['name']??'Staff'} • STF-${d.id.substring(0,6).toUpperCase()}'),subtitle:Text('Licence: ${x['licenceStatus']??'Not verified'} • ${x['approved']==true?'Approved':'Pending'}'),trailing:TextButton(onPressed:x['approved']==true?null:()async{try{await invoke('approveStaff',{'staffId':d.id});if(c.mounted)msg(c,'Staff approved');}catch(e){if(c.mounted)msg(c,e);}},child:const Text('Approve'))));})]);});}
class AdminRoutes extends StatelessWidget {
 const AdminRoutes({super.key});
 @override Widget build(BuildContext context) => StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
  stream:db.collection('customers').where('approved',isEqualTo:true).snapshots(),
  builder:(context,snapshot){
   if(snapshot.hasError)return Center(child:Text('${snapshot.error}'));
   if(!snapshot.hasData)return const Waiting();
   return ListView(padding:const EdgeInsets.all(18),children:[
    const PageHeader('Route Management','Publish approved customer routes to assigned staff'),
    ...snapshot.data!.docs.map((doc){
     final data=doc.data();
     final staff='${data['staffId']??''}';
     final published=data['routePublished']==true;
     return Card(child:ListTile(
      title:Text('${data['name']??'Customer'}'),
      subtitle:Text('${data['address']??''}\nStaff: ${staff.isEmpty?'Not assigned':staff}\n${published?'Published':'Not published'}'),
      isThreeLine:true,
      leading:IconButton(icon:const Icon(Icons.map),onPressed:()=>openMap('${data['address']??''}')),
      trailing:TextButton(
       onPressed:staff.isEmpty||published?null:()async{
        try{
         await invoke('publishRoute',{'customerId':doc.id});
         if(context.mounted)msg(context,'Route published');
        }catch(error){if(context.mounted)msg(context,error);}
       },child:Text(published?'Published':'Publish')),
     ));
    }),
   ]);
  },
 );
}
// Legacy MilkRoute Voice functionality remains accessible to the Admin.
class AdminMore extends StatelessWidget{const AdminMore({super.key});@override Widget build(BuildContext c)=>ListView(padding:const EdgeInsets.all(18),children:[const PageHeader('More','Calendar approvals, billing and account'),ListTile(leading:const Icon(Icons.calendar_month),title:const Text('Calendar approvals'),onTap:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>const AdminCalendar()))),ListTile(leading:const Icon(Icons.mic),title:const Text('Original MilkRoute Voice: timetable, houses, voice and billing'),onTap:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>const MilkRouteHomePage()))),ListTile(leading:const Icon(Icons.receipt_long),title:const Text('Delivery reports and billing'),onTap:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>const AdminDeliveryHistory()))),const ListTile(leading:Icon(Icons.notifications_outlined),title:Text('Notifications: pending approvals appear in the lists')),ListTile(leading:const Icon(Icons.logout),title:const Text('Sign out'),onTap:auth.signOut)]);}
class AdminCalendar extends StatelessWidget{const AdminCalendar({super.key});@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Calendar requests')),body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('requests').snapshots(),builder:(c,s){if(!s.hasData)return const Waiting();return ListView(children:s.data!.docs.map((d)=>Card(child:ListTile(title:Text('${d.data()['date']} • ${d.data()['quantity']} litres'),subtitle:Text('Customer ${d.data()['customerId']} • ${d.data()['status']}'),trailing:d.data()['status']=='pending'?TextButton(onPressed:()async{try{await invoke('approveRequest',{'requestId':d.id});if(c.mounted)msg(c,'Request approved');}catch(e){if(c.mounted)msg(c,e);}},child:const Text('Approve')):const Icon(Icons.check_circle,color:green)))).toList());}));}
class AdminDeliveryHistory extends StatelessWidget{const AdminDeliveryHistory({super.key});@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Delivery reports')),body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('deliveries').limit(100).snapshots(),builder:(c,s){if(!s.hasData)return const Waiting();return ListView(children:s.data!.docs.map((d)=>ListTile(title:Text('${d.data()['date']} • ${d.data()['slot']}'),subtitle:Text('Customer ${d.data()['customerId']} • ${d.data()['quantity']} L'),trailing:Text('${d.data()['status']}'))).toList());}));}
class StaffOverview extends StatelessWidget{const StaffOverview({super.key});@override Widget build(BuildContext c){final uid=auth.currentUser!.uid;return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('customers').where('staffId',isEqualTo:uid).snapshots(),builder:(c,s){if(!s.hasData)return const Waiting();final rows=s.data!.docs.where((x)=>x.data()['approved']==true).toList();final litres=rows.fold<double>(0,(n,d)=>n+((d.data()['quantity'] as num?)?.toDouble()??0));return ListView(padding:const EdgeInsets.all(18),children:[const PageHeader('Staff Dashboard','Today\'s assigned deliveries'),Panel(child:Column(children:[ListTile(title:const Text('Assigned customers'),trailing:Text('${rows.length}')),ListTile(title:const Text('Total daily milk'),trailing:Text('${litres.toStringAsFixed(1)} L'))])),const SizedBox(height:16),...rows.map((d)=>ListTile(title:Text('${d.data()['name']}'),subtitle:Text('${d.data()['address']}')))]);});}}
class StaffRoute extends StatelessWidget{const StaffRoute({super.key});@override Widget build(BuildContext c){final uid=auth.currentUser!.uid;return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('customers').where('staffId',isEqualTo:uid).snapshots(),builder:(c,s){if(!s.hasData)return const Waiting();return ListView(padding:const EdgeInsets.all(18),children:[const PageHeader('Today\'s Route','Approved and assigned customers only'),...s.data!.docs.where((d)=>d.data()['approved']==true && d.data()['routePublished']==true).map((d)=>Card(child:ListTile(title:Text('${d.data()['name']} • ${d.data()['quantity']} L'),subtitle:Text('${d.data()['address']}'),trailing:IconButton(icon:const Icon(Icons.navigation,color:green),onPressed:()=>openMap('${d.data()['address']}')))))]);});}}
class StaffDeliveries extends StatelessWidget{const StaffDeliveries({super.key});@override Widget build(BuildContext c){final uid=auth.currentUser!.uid;return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('customers').where('staffId',isEqualTo:uid).snapshots(),builder:(c,s){if(!s.hasData)return const Waiting();return ListView(padding:const EdgeInsets.all(18),children:[const PageHeader('Deliveries','Token required to confirm milk handover'),...s.data!.docs.where((d)=>d.data()['approved']==true).map((d)=>Card(child:ListTile(title:Text('${d.data()['name']}'),subtitle:Text('${d.data()['quantity']} litres • ${d.data()['address']}'),trailing:TextButton(onPressed:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>StaffTokenScreen(customerId:d.id,name:'${d.data()['name']}'))),child:const Text('Verify')))))]);});}}
class StaffTokenScreen extends StatefulWidget{final String customerId,name;const StaffTokenScreen({super.key,required this.customerId,required this.name});@override State<StaffTokenScreen> createState()=>_StaffTokenScreenState();}
class _StaffTokenScreenState extends State<StaffTokenScreen>{final code=TextEditingController();String slot='morning';@override void dispose(){code.dispose();super.dispose();}
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Verify milk delivery')),body:ListView(padding:const EdgeInsets.all(18),children:[PageHeader(widget.name,'Enter the code the customer shares after receiving milk.'),DropdownButtonFormField<String>(value:slot,items:const [DropdownMenuItem(value:'morning',child:Text('Morning')),DropdownMenuItem(value:'evening',child:Text('Evening')),DropdownMenuItem(value:'night',child:Text('Night'))],onChanged:(v)=>setState(()=>slot=v??'morning')),TextField(controller:code,keyboardType:TextInputType.number,maxLength:6,decoration:const InputDecoration(labelText:'Six-digit customer token')),const SizedBox(height:16),FilledButton(onPressed:()async{try{final id='${dateKey(DateTime.now())}_${widget.customerId}_$slot';await invoke('verifyDelivery',{'deliveryId':id,'token':code.text.trim()});if(c.mounted)msg(c,'Delivery confirmed');}catch(e){if(c.mounted)msg(c,e);}},child:const Text('Verify and confirm')),const SizedBox(height:16),const Panel(child:Text('No manual Delivered bypass. If the customer reports Not Received, Admin must review the dispute.'))]));}
class StaffCalendar extends StatelessWidget{const StaffCalendar({super.key});@override Widget build(BuildContext c){final uid=auth.currentUser!.uid;return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('requests').where('staffId',isEqualTo:uid).snapshots(),builder:(c,s){if(!s.hasData)return const Waiting();return ListView(padding:const EdgeInsets.all(18),children:[const PageHeader('Staff Calendar','Approved future customer changes'),...s.data!.docs.where((d)=>d.data()['status']=='approved').map((d)=>Card(child:ListTile(title:Text('${d.data()['date']}'),subtitle:Text('${d.data()['quantity']} L • Customer ${d.data()['customerId']}'))))]);});}}
class StaffMore extends StatelessWidget{const StaffMore({super.key});@override Widget build(BuildContext c)=>ListView(padding:const EdgeInsets.all(18),children:[const PageHeader('More','Staff profile and settings'),ListTile(title:const Text('Driving licence and vehicle profile'),leading:const Icon(Icons.badge_outlined),onTap:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>const StaffLicence()))),ListTile(title:const Text('Delivery history'),leading:const Icon(Icons.history),onTap:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>const StaffHistory()))),const ListTile(title:Text('Notifications'),leading:Icon(Icons.notifications_outlined)),ListTile(title:const Text('Sign out'),leading:const Icon(Icons.logout),onTap:auth.signOut)]);}
class StaffLicence extends StatefulWidget{const StaffLicence({super.key});@override State<StaffLicence> createState()=>_StaffLicenceState();}
class _StaffLicenceState extends State<StaffLicence>{final number=TextEditingController(),vehicle=TextEditingController(),expiry=TextEditingController();@override void dispose(){number.dispose();vehicle.dispose();expiry.dispose();super.dispose();}
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Driving licence')),body:ListView(padding:const EdgeInsets.all(18),children:[const Panel(child:Text('Driving licence upload and Admin verification must be connected to a secure Firebase Storage and trusted backend workflow.')),TextField(controller:number,decoration:const InputDecoration(labelText:'Licence number')),TextField(controller:vehicle,decoration:const InputDecoration(labelText:'Vehicle class / registration')),TextField(controller:expiry,decoration:const InputDecoration(labelText:'Expiry date')),const SizedBox(height:12),OutlinedButton.icon(onPressed:null,icon:Icon(Icons.upload_file),label:Text('Document upload: backend integration required'))]));}
class StaffHistory extends StatelessWidget{const StaffHistory({super.key});@override Widget build(BuildContext c){final uid=auth.currentUser!.uid;return Scaffold(appBar:AppBar(title:const Text('Delivery history')),body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('deliveries').where('staffId',isEqualTo:uid).snapshots(),builder:(c,s){if(!s.hasData)return const Waiting();return ListView(children:s.data!.docs.map((d)=>ListTile(title:Text('${d.data()['date']} • ${d.data()['slot']}'),subtitle:Text('${d.data()['quantity']} L'),trailing:Text('${d.data()['status']}'))).toList());}));}}

class AuthScreen extends StatefulWidget{final String role;final bool startRegistration;const AuthScreen({super.key,required this.role,this.startRegistration=false});@override State<AuthScreen> createState()=>_AuthScreenState();}
class _AuthScreenState extends State<AuthScreen>{bool register=false,busy=false;final email=TextEditingController(),password=TextEditingController(),name=TextEditingController(),phone=TextEditingController(),address=TextEditingController(),litres=TextEditingController(text:'2');DateTime start=DateTime.now();String slot='morning';
 @override void initState(){super.initState();register=widget.startRegistration;}
 @override void dispose(){for(final t in [email,password,name,phone,address,litres]){t.dispose();}super.dispose();}
 Future<void> submit()async{setState(()=>busy=true);bool success=false;try{if(register){if(widget.role=='admin')throw Exception('Admin accounts must be provisioned securely.');final q=double.tryParse(litres.text);if(name.text.trim().isEmpty||phone.text.trim().isEmpty||(widget.role=='customer'&&(address.text.trim().isEmpty||q==null||q<=0)))throw Exception('Complete your details and enter valid litres.');final credential=await auth.createUserWithEmailAndPassword(email:email.text.trim(),password:password.text);final uid=credential.user!.uid;final batch=db.batch();batch.set(db.collection('users').doc(uid),{'name':name.text.trim(),'phone':phone.text.trim(),'email':email.text.trim(),'role':widget.role,'approved':false,'licenceStatus':widget.role=='staff'?'not_submitted':null,'createdAt':FieldValue.serverTimestamp()});if(widget.role=='customer')batch.set(db.collection('customers').doc(uid),{'name':name.text.trim(),'phone':phone.text.trim(),'email':email.text.trim(),'address':address.text.trim(),'quantity':q,'slot':slot,'startDate':dateKey(start),'customerId':'CUS-${uid.substring(0,6).toUpperCase()}','staffId':null,'approved':false,'createdAt':FieldValue.serverTimestamp()});await batch.commit();success=true;}else{final result=await auth.signInWithEmailAndPassword(email:email.text.trim(),password:password.text);final profile=await db.collection('users').doc(result.user!.uid).get();if(profile.data()?['role']!=widget.role){await auth.signOut();throw Exception('This account does not have ${widget.role} access.');}success=true;}}catch(e){if(mounted)msg(context,e);}if(mounted){setState(()=>busy=false);if(success)Navigator.of(context).popUntil((r)=>r.isFirst);}}
 Future<void> reset()async{if(email.text.trim().isEmpty){msg(context,'Enter your email first.');return;}try{await auth.sendPasswordResetEmail(email:email.text.trim());if(mounted)msg(context,'Password reset email sent.');}catch(e){if(mounted)msg(context,e);}}
 @override Widget build(BuildContext c)=>Scaffold(body:LayoutBuilder(builder:(c,sz){final wide=sz.maxWidth>=760;final form=Panel(child:Form(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[const Center(child:Brand(large:true)),const SizedBox(height:20),Text(register?(widget.role=='staff'?'Register Delivery Staff':'Create your account'):'${widget.role=='admin'?'Admin':widget.role=='staff'?'Delivery Staff':'Customer'} Login',style:Theme.of(c).textTheme.headlineSmall),const SizedBox(height:12),if(register)...[TextField(controller:name,decoration:const InputDecoration(labelText:'Full name',prefixIcon:Icon(Icons.person_outline))),TextField(controller:phone,keyboardType:TextInputType.phone,decoration:const InputDecoration(labelText:'Mobile number',prefixIcon:Icon(Icons.phone_outlined)))],TextField(controller:email,keyboardType:TextInputType.emailAddress,decoration:const InputDecoration(labelText:'Email',prefixIcon:Icon(Icons.email_outlined))),TextField(controller:password,obscureText:true,decoration:const InputDecoration(labelText:'Password',prefixIcon:Icon(Icons.lock_outline))),if(register&&widget.role=='customer')...[TextField(controller:address,decoration:const InputDecoration(labelText:'Delivery address',prefixIcon:Icon(Icons.location_on_outlined))),OutlinedButton.icon(onPressed:()=>openMap(address.text),icon:const Icon(Icons.map_outlined),label:const Text('Set / check map location')),DropdownButtonFormField<String>(value:slot,items:const [DropdownMenuItem(value:'morning',child:Text('Morning')),DropdownMenuItem(value:'evening',child:Text('Evening')),DropdownMenuItem(value:'night',child:Text('Night'))],onChanged:(v)=>setState(()=>slot=v??'morning'),decoration:const InputDecoration(labelText:'Delivery slot')),TextField(controller:litres,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Daily milk (litres)')),ListTile(title:Text('Start: ${dateKey(start)}'),trailing:const Icon(Icons.calendar_month),onTap:()async{final v=await showDatePicker(context:c,initialDate:start,firstDate:DateTime.now(),lastDate:DateTime.now().add(const Duration(days:365)));if(v!=null)setState(()=>start=v);})],const SizedBox(height:14),FilledButton(onPressed:busy?null:submit,child:Text(register?'Submit registration':'Sign in')),if(widget.role!='admin')TextButton(onPressed:()=>setState(()=>register=!register),child:Text(register?'Already registered? Sign in':widget.role=='staff'?'Register as Delivery Staff':'New Customer? Register')),if(!register)TextButton(onPressed:reset,child:const Text('Forgot password?')),const Text('Fingerprint unlock is optional after initial sign-in.',textAlign:TextAlign.center,style:TextStyle(fontSize:12,color:Colors.black54))])));
 return Center(child:SingleChildScrollView(padding:const EdgeInsets.all(20),child:ConstrainedBox(constraints:BoxConstraints(maxWidth:wide?1000:420),child:wide?Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Brand(large:true),const SizedBox(height:25),Text('Fresh milk delivered\nto your home',style:Theme.of(c).textTheme.headlineLarge?.copyWith(color:green,fontWeight:FontWeight.bold)),const SizedBox(height:20),const Text('One MilkWay customer account for deliveries, calendars and bills.')])),const SizedBox(width:50),Expanded(child:form)]):form)));}));}
class CustomerShell extends StatefulWidget{final String uid;final bool approved;const CustomerShell({super.key,required this.uid,required this.approved});@override State<CustomerShell> createState()=>_CustomerShellState();}
class _CustomerShellState extends State<CustomerShell>{int tab=0;final labels=['Home','Deliveries','Calendar','Profile','More'];final icons=[Icons.home_outlined,Icons.local_shipping_outlined,Icons.calendar_month_outlined,Icons.person_outline,Icons.more_horiz];
 @override Widget build(BuildContext c){final wide=MediaQuery.sizeOf(c).width>=760;Widget body=switch(tab){0=>Dashboard(uid:widget.uid,approved:widget.approved),1=>Delivery(uid:widget.uid,approved:widget.approved),2=>Calendar(uid:widget.uid,approved:widget.approved),3=>Profile(uid:widget.uid),_=>const More()};return Scaffold(appBar:AppBar(title:const Brand(),actions:[IconButton(onPressed:()=>setState(()=>tab=4),icon:const Icon(Icons.notifications_none))]),body:Row(children:[if(wide)NavigationRail(selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),labelType:NavigationRailLabelType.all,destinations:List.generate(labels.length,(i)=>NavigationRailDestination(icon:Icon(icons[i]),label:Text(labels[i])))),Expanded(child:Center(child:ConstrainedBox(constraints:BoxConstraints(maxWidth:wide?1000:600),child:body)))]),bottomNavigationBar:wide?null:NavigationBar(selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),destinations:List.generate(labels.length,(i)=>NavigationDestination(icon:Icon(icons[i]),label:labels[i]))));}}
class Dashboard extends StatelessWidget{final String uid;final bool approved;const Dashboard({super.key,required this.uid,required this.approved});@override Widget build(BuildContext c)=>StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:db.collection('customers').doc(uid).snapshots(),builder:(c,s){if(!s.hasData)return const Waiting();final d=s.data!.data()??{};return ListView(padding:const EdgeInsets.all(18),children:[Text('Welcome, ${d['name']??'Customer'}',style:Theme.of(c).textTheme.headlineSmall),const SizedBox(height:16),Panel(child:ListTile(leading:Icon(approved?Icons.verified:Icons.hourglass_top,color:approved?green:gold),title:Text(approved?'Registration approved':'CUS account - Pending approval'),subtitle:Text('Customer ID: ${d['customerId']??''}'))),const SizedBox(height:14),Panel(child:Column(children:[ListTile(title:const Text('Assigned delivery staff'),subtitle:Text('${d['staffId']??'Awaiting assignment'}')),ListTile(title:const Text('Next delivery'),subtitle:Text('${d['slot']??'morning'} - ${d['quantity']??0} litres'))])),const SizedBox(height:14),const Panel(child:Text('After receiving milk, open Deliveries and select Received to obtain your verification token.'))]);});}
class Delivery extends StatelessWidget {
 final String uid;final bool approved;
 const Delivery({super.key,required this.uid,required this.approved});
 @override Widget build(BuildContext context)=>StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(
  stream:db.collection('customers').doc(uid).snapshots(),builder:(context,profile){
   if(profile.hasError)return Center(child:Text('Customer error: ${profile.error}'));
   if(!profile.hasData)return const Waiting();
   final customer=profile.data!.data()??{};
   final slot='${customer['slot']??'morning'}';
   final id='${dateKey(DateTime.now())}_${uid}_$slot';
   return StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(
    stream:db.collection('deliveries').doc(id).snapshots(),builder:(context,s){
     if(s.hasError)return Center(child:Text('Delivery error: ${s.error}'));
     if(!s.hasData)return const Waiting();
     final data=s.data!.data()??{};
     final status='${data['status']??'pending'}';
     final q=(data['quantity'] as num?)?.toDouble()??(customer['quantity'] as num?)?.toDouble()??0;
     return ListView(padding:const EdgeInsets.all(18),children:[
      Text('Today\'s Delivery',style:Theme.of(context).textTheme.headlineSmall),const SizedBox(height:15),
      Panel(child:Column(children:[ListTile(title:Text('${slot.toUpperCase()} - $q L'),subtitle:Text('Customer ${customer['customerId']??uid}')),ListTile(title:const Text('Assigned Staff'),subtitle:Text('${customer['staffId']??'Not assigned'}')),ListTile(title:const Text('Delivery status'),subtitle:Text(status.replaceAll('_',' ').toUpperCase()))])),
      const SizedBox(height:15),
      if(!approved)const Panel(child:Text('Your registration is pending Admin approval.'))
      else if(customer['staffId']==null)const Panel(child:Text('Admin has not assigned delivery staff yet.'))
      else if(status=='delivered')const Panel(child:ListTile(leading:Icon(Icons.verified,color:green),title:Text('Received - token verified'),subtitle:Text('Your delivery receipt is confirmed.')))
      else if(status=='not_received')const Panel(child:ListTile(leading:Icon(Icons.report_problem,color:Colors.orange),title:Text('Not Received'),subtitle:Text('Report submitted. Admin review required.')))
      else ...[
       Text('Did you receive your milk?',style:Theme.of(context).textTheme.titleLarge),const SizedBox(height:12),
       FilledButton.icon(onPressed:()async{try{
        final result=await invoke('confirmReceived',{'deliveryId':id});
        if(context.mounted)showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Your one-time delivery token'),content:Column(mainAxisSize:MainAxisSize.min,children:[Text('${result['token']}',style:const TextStyle(fontSize:34,fontWeight:FontWeight.bold,color:green)),const SizedBox(height:8),const Text('Share this code only after receiving your milk. Staff must verify it before delivery is completed.')]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Close'))]));
       }catch(e){if(context.mounted)msg(context,e);}},icon:const Icon(Icons.check_circle_outline),label:Text(status=='awaiting_verification'?'Generate replacement token':'Received')),
       OutlinedButton.icon(onPressed:()async{try{await invoke('reportNotReceived',{'deliveryId':id});if(context.mounted)msg(context,'Not Received reported to Admin.');}catch(e){if(context.mounted)msg(context,e);}},icon:const Icon(Icons.warning_amber),label:const Text('Not Received')),
       if(status=='awaiting_verification')const Text('Awaiting staff verification. A new token invalidates the previous one.',style:TextStyle(color:Colors.orange)),
      ],
      const SizedBox(height:22),Text('Delivery History',style:Theme.of(context).textTheme.titleLarge),
      OutlinedButton.icon(onPressed:()=>openMap('${customer['address']??''}'),icon:const Icon(Icons.map_outlined),label:const Text('Open my delivery address in Google Maps')),
      DeliveryRecords(uid:uid),
     ]);
    });
  });
}
class Calendar extends StatefulWidget{final String uid;final bool approved;const Calendar({super.key,required this.uid,required this.approved});@override State<Calendar> createState()=>_CalendarState();}
class _CalendarState extends State<Calendar>{DateTime selected=DateTime.now().add(const Duration(days:1));String kind='extra';final litres=TextEditingController(text:'3');@override void dispose(){litres.dispose();super.dispose();}
 @override Widget build(BuildContext c)=>ListView(padding:const EdgeInsets.all(18),children:[Text('Delivery Calendar',style:Theme.of(c).textTheme.headlineSmall),CalendarDatePicker(initialDate:selected,firstDate:DateTime.now(),lastDate:DateTime.now().add(const Duration(days:365)),onDateChanged:(d)=>setState(()=>selected=d)),Panel(child:Column(children:[Text('Request for ${dateKey(selected)}'),DropdownButtonFormField<String>(value:kind,items:const [DropdownMenuItem(value:'extra',child:Text('Extra milk')),DropdownMenuItem(value:'less',child:Text('Less milk')),DropdownMenuItem(value:'none',child:Text('No milk'))],onChanged:(v)=>setState(()=>kind=v??'extra')),if(kind!='none')TextField(controller:litres,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Total litres requested')),const SizedBox(height:10),FilledButton(onPressed:widget.approved?()async{try{final q=kind=='none'?0:double.parse(litres.text);if(q<0)throw Exception('Invalid quantity');await db.collection('requests').add({'customerId':widget.uid,'date':dateKey(selected),'quantity':q,'type':kind,'status':'pending','createdAt':FieldValue.serverTimestamp()});if(c.mounted)msg(c,'Sent for Admin approval');}catch(e){if(c.mounted)msg(c,e);}}:null,child:const Text('Request change'))])),const SizedBox(height:15),StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('requests').where('customerId',isEqualTo:widget.uid).snapshots(),builder:(c,s)=>!s.hasData?const LinearProgressIndicator():Column(children:s.data!.docs.map((d)=>ListTile(title:Text('${d.data()['date']} - ${d.data()['quantity']} L'),subtitle:Text('${d.data()['status']}'))).toList()))]);}
class Profile extends StatelessWidget{final String uid;const Profile({super.key,required this.uid});@override Widget build(BuildContext c)=>StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:db.collection('customers').doc(uid).snapshots(),builder:(c,s){if(!s.hasData)return const Waiting();final d=s.data!.data()??{};return ListView(padding:const EdgeInsets.all(18),children:[Text('My Profile',style:Theme.of(c).textTheme.headlineSmall),Panel(child:Column(children:[ListTile(title:Text('${d['name']??''}'),subtitle:Text('${d['customerId']??''}')),ListTile(title:const Text('Mobile'),subtitle:Text('${d['phone']??''}')),ListTile(title:const Text('Address'),subtitle:Text('${d['address']??''}')),ListTile(title:const Text('Assigned staff'),subtitle:Text('${d['staffId']??'Not assigned'}'))]))]);});}
class DeliveryRecords extends StatelessWidget {
 final String uid;const DeliveryRecords({super.key,required this.uid});
 @override Widget build(BuildContext context)=>StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
  stream:db.collection('deliveries').where('customerId',isEqualTo:uid).snapshots(),builder:(context,s){
   if(s.hasError)return Text('Unable to load delivery history: ${s.error}');
   if(!s.hasData)return const LinearProgressIndicator();
   final docs=s.data!.docs.toList()..sort((a,b)=>'${b.data()['date']}'.compareTo('${a.data()['date']}'));
   if(docs.isEmpty)return const ListTile(title:Text('No delivery records yet'));
   return Column(children:docs.take(60).map((d){final x=d.data();final status='${x['status']??'pending'}';return Card(child:ListTile(leading:Icon(status=='delivered'?Icons.verified:Icons.local_shipping_outlined,color:status=='delivered'?green:Colors.orange),title:Text('${x['date']??''} - ${x['slot']??''}'),subtitle:Text('${x['quantity']??0} L'),trailing:Text(status.replaceAll('_',' '))));}).toList());
  });
}
class CustomerHistoryPage extends StatelessWidget {
 final String uid;const CustomerHistoryPage({super.key,required this.uid});
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Delivery confirmations')),body:ListView(padding:const EdgeInsets.all(16),children:[DeliveryRecords(uid:uid)]));
}
class CustomerBillingPage extends StatelessWidget {
 final String uid;const CustomerBillingPage({super.key,required this.uid});
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Bills & payments')),body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('deliveries').where('customerId',isEqualTo:uid).snapshots(),builder:(context,s){
  if(s.hasError)return Center(child:Text('${s.error}'));if(!s.hasData)return const Waiting();
  final month=dateKey(DateTime.now()).substring(0,7);
  final delivered=s.data!.docs.where((d)=>'${d.data()['date']??''}'.startsWith(month)&&d.data()['status']=='delivered').toList();
  final total=delivered.fold<double>(0,(n,d)=>n+((d.data()['quantity'] as num?)?.toDouble()??0));
  return ListView(padding:const EdgeInsets.all(18),children:[Panel(child:Column(children:[ListTile(title:Text('Month: $month'),subtitle:const Text('Only verified deliveries count toward consumption.')),ListTile(title:const Text('Confirmed deliveries'),trailing:Text('${delivered.length}')),ListTile(title:const Text('Delivered milk'),trailing:Text('${total.toStringAsFixed(2)} L'))])),const SizedBox(height:15),const Panel(child:Text('Amount payable requires an Admin-configured rate per litre, discounts and billing rules. No amount is guessed here.'))]);
 }));
}
class CustomerNotificationsPage extends StatelessWidget {
 final String uid;const CustomerNotificationsPage({super.key,required this.uid});
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Notifications & status')),body:ListView(padding:const EdgeInsets.all(18),children:[const Text('Your latest approvals and deliveries update automatically.'),StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:db.collection('customers').doc(uid).snapshots(),builder:(context,s){if(!s.hasData)return const LinearProgressIndicator();final d=s.data!.data()??{};return ListTile(leading:Icon(d['approved']==true?Icons.verified:Icons.hourglass_top,color:green),title:Text(d['approved']==true?'Registration approved':'Registration awaiting approval'),subtitle:Text('Assigned staff: ${d['staffId']??'Pending'}'));}),const Divider(),DeliveryRecords(uid:uid)]));
}
class BiometricPreference extends StatefulWidget{const BiometricPreference({super.key});@override State<BiometricPreference> createState()=>_BiometricPreferenceState();}
class _BiometricPreferenceState extends State<BiometricPreference>{bool enabled=false;
 @override void initState(){super.initState();load();}
 Future<void> load()async{final p=await SharedPreferences.getInstance();if(mounted)setState(()=>enabled=p.getBool('milkway_biometric_${auth.currentUser?.uid}')??false);}
 Future<void> change(bool value)async{try{if(value){final enrolled=await LocalAuthentication().getAvailableBiometrics();if(enrolled.isEmpty)throw Exception('No enrolled biometrics found on this device.');final ok=await LocalAuthentication().authenticate(localizedReason:'Enable MilkWay fingerprint unlock',biometricOnly:true);if(!ok)return;}final p=await SharedPreferences.getInstance();await p.setBool('milkway_biometric_${auth.currentUser?.uid}',value);if(mounted)setState(()=>enabled=value);}catch(e){if(mounted)msg(context,e);}}
 @override Widget build(BuildContext context)=>SwitchListTile(title:const Text('Enable fingerprint option'),subtitle:const Text('Stores your preference. A secure startup unlock gate still needs integration.'),value:enabled,onChanged:change);
}
class More extends StatelessWidget{const More({super.key});
 @override Widget build(BuildContext context){final uid=auth.currentUser?.uid;return ListView(padding:const EdgeInsets.all(18),children:[Text('More',style:Theme.of(context).textTheme.headlineSmall),
  Card(child:ListTile(leading:const Icon(Icons.verified_outlined),title:const Text('Delivery confirmations'),trailing:const Icon(Icons.chevron_right),onTap:uid==null?null:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>CustomerHistoryPage(uid:uid))))),
  Card(child:ListTile(leading:const Icon(Icons.notifications_outlined),title:const Text('Notifications'),trailing:const Icon(Icons.chevron_right),onTap:uid==null?null:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>CustomerNotificationsPage(uid:uid))))),
  Card(child:ListTile(leading:const Icon(Icons.receipt_long),title:const Text('Bills & payments'),trailing:const Icon(Icons.chevron_right),onTap:uid==null?null:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>CustomerBillingPage(uid:uid))))),
  const Card(child:ListTile(leading:Icon(Icons.language),title:Text('Language'),subtitle:Text('English; Tamil and Telugu localization planned'))),
  const Card(child:ListTile(leading:Icon(Icons.help_outline),title:Text('Help & support'),subtitle:Text('Contact your milk delivery Admin'))),
  const Card(child:BiometricPreference()),
  Card(child:ListTile(leading:const Icon(Icons.logout),title:const Text('Sign out'),onTap:auth.signOut)),
 ]);}
}
Future<void> openMap(String address) async {
  final destination = address.trim();
  if (destination.isEmpty) return;
  final uri = Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'destination': destination,
    'travelmode': 'driving',
  });
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    await launchUrl(uri, mode: LaunchMode.platformDefault);
  }
}

// Original user-provided MilkRoute Voice implementation (preserved).
const Color _creamBg = Color(0xFFFBF7EE);
const Color _milkCard = Color(0xFFFFFCF7);
const Color _headerWarmCream = Color(0xFFF6F1E6);
const Color _warmBorder = Color(0xFFE5DAC2);
const Color _emerald = Color(0xFF15803D);
const Color _dairySlate = Color(0xFF1E293B);

const List<Color> _personDotPalette = [
  Color(0xFF15803D),
  Color(0xFF0284C7),
  Color(0xFFD97706),
  Color(0xFF7C3AED),
  Color(0xFFDC2626),
  Color(0xFF0D9488),
  Color(0xFFDB2777),
  Color(0xFF4F46E5),
];

const String _appLogoAssetPath = 'assets/images/milkroute_cow_logo.png';

const String _housesKey = 'milkroute_fresh_houses_v2';
const String _recordsKey = 'milkroute_fresh_records_v2';
const String _activityLogKey = 'milkroute_fresh_activity_log_v2';
const String _ownerIdKey = 'milkroute_fresh_owner_id_v2';
const String _ownerSessionKey = 'milkroute_fresh_owner_signed_in_v2';
const String _usersMapKey = 'milkroute_fresh_users_map_v2';
const String _voiceLangKey = 'milkroute_fresh_voice_lang_v2';
const String _tomorrowVoiceMarksKey = 'milkroute_fresh_tomorrow_voice_marks_v2';

const Map<String, String> _voiceLangLabels = {
  'en_IN': 'English',
  'ta_IN': 'தமிழ்',
  'te_IN': 'తెలుగు',
};

const Map<String, List<String>> _localeCandidatesByVoiceLang = {
  'en_IN': ['en_IN', 'en-IN', 'en_US', 'en-US', 'en'],
  'ta_IN': ['ta_IN', 'ta-IN', 'ta'],
  'te_IN': ['te_IN', 'te-IN', 'te'],
};

void legacyMilkRouteMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MilkRouteVoiceApp());
}

class MilkRouteVoiceApp extends StatelessWidget {
  const MilkRouteVoiceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MilkRoute Voice',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _emerald,
          surface: _creamBg,
        ),
        scaffoldBackgroundColor: _creamBg,
      ),
      home: const MilkRouteHomePage(),
    );
  }
}

enum SlotType { morning, evening, night }

enum SlotStatus { none, pending, delivered, noMilk, missed }

enum PlanPreset {
  defaultPlan,
  noMilk,
  morningOnly,
  eveningOnly,
  nightOnly,
  extraHalfL,
  extraOneL,
  lessHalfL,
  extraTwoL,
}

class CustomSchedulePlan {
  final PlanPreset preset;
  final DateTime fromDate;
  final DateTime toDate;
  final String label;

  const CustomSchedulePlan({
    required this.preset,
    required this.fromDate,
    required this.toDate,
    required this.label,
  });

  Map<String, dynamic> toJson() => {
        'preset': preset.name,
        'fromDate': fromDate.toIso8601String(),
        'toDate': toDate.toIso8601String(),
        'label': label,
      };

  factory CustomSchedulePlan.fromJson(Map<String, dynamic> json) {
    final presetName = json['preset']?.toString() ?? 'defaultPlan';
    final matched = PlanPreset.values.firstWhere(
      (p) => p.name == presetName,
      orElse: () => PlanPreset.defaultPlan,
    );
    return CustomSchedulePlan(
      preset: matched,
      fromDate:
          DateTime.tryParse(json['fromDate']?.toString() ?? '') ?? DateTime.now(),
      toDate:
          DateTime.tryParse(json['toDate']?.toString() ?? '') ?? DateTime.now(),
      label: json['label']?.toString() ?? 'Custom Plan',
    );
  }
}

class HouseCustomer {
  final String id;
  final String code;
  final String doorNo;
  final String name;
  final String phone;
  final String routeAddress;
  final String googleMapUrl;
  final double ratePerLiter;
  final double defaultMorningL;
  final double defaultEveningL;
  final double defaultNightL;
  final CustomSchedulePlan? activePlan;

  const HouseCustomer({
    required this.id,
    required this.code,
    required this.doorNo,
    required this.name,
    required this.phone,
    this.routeAddress = '',
    this.googleMapUrl = '',
    required this.ratePerLiter,
    required this.defaultMorningL,
    required this.defaultEveningL,
    required this.defaultNightL,
    this.activePlan,
  });

  HouseCustomer copyWith({
    String? id,
    String? code,
    String? doorNo,
    String? name,
    String? phone,
    String? routeAddress,
    String? googleMapUrl,
    double? ratePerLiter,
    double? defaultMorningL,
    double? defaultEveningL,
    double? defaultNightL,
    CustomSchedulePlan? activePlan,
    bool clearPlan = false,
  }) {
    return HouseCustomer(
      id: id ?? this.id,
      code: code ?? this.code,
      doorNo: doorNo ?? this.doorNo,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      routeAddress: routeAddress ?? this.routeAddress,
      googleMapUrl: googleMapUrl ?? this.googleMapUrl,
      ratePerLiter: ratePerLiter ?? this.ratePerLiter,
      defaultMorningL: defaultMorningL ?? this.defaultMorningL,
      defaultEveningL: defaultEveningL ?? this.defaultEveningL,
      defaultNightL: defaultNightL ?? this.defaultNightL,
      activePlan: clearPlan ? null : (activePlan ?? this.activePlan),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'code': code,
        'doorNo': doorNo,
        'name': name,
        'phone': phone,
        'routeAddress': routeAddress,
        'googleMapUrl': googleMapUrl,
        'ratePerLiter': ratePerLiter,
        'defaultMorningL': defaultMorningL,
        'defaultEveningL': defaultEveningL,
        'defaultNightL': defaultNightL,
        'activePlan': activePlan?.toJson(),
      };

  factory HouseCustomer.fromJson(Map<String, dynamic> json) => HouseCustomer(
        id: json['id']?.toString() ?? '',
        code: json['code']?.toString() ?? '#101',
        doorNo: json['doorNo']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        phone: json['phone']?.toString() ?? '',
        routeAddress: json['routeAddress']?.toString() ?? '',
        googleMapUrl: json['googleMapUrl']?.toString() ?? '',
        ratePerLiter: (json['ratePerLiter'] as num?)?.toDouble() ?? 44.0,
        defaultMorningL: (json['defaultMorningL'] as num?)?.toDouble() ?? 0.0,
        defaultEveningL: (json['defaultEveningL'] as num?)?.toDouble() ?? 0.0,
        defaultNightL: (json['defaultNightL'] as num?)?.toDouble() ?? 0.0,
        activePlan: json['activePlan'] is Map
            ? CustomSchedulePlan.fromJson(
                Map<String, dynamic>.from(json['activePlan'] as Map))
            : null,
      );
}

class SlotEntry {
  final SlotStatus status;
  final double liters;
  final String? updatedBy;

  const SlotEntry({
    this.status = SlotStatus.none,
    this.liters = 0.0,
    this.updatedBy,
  });

  SlotEntry copyWith({
    SlotStatus? status,
    double? liters,
    String? updatedBy,
  }) {
    return SlotEntry(
      status: status ?? this.status,
      liters: liters ?? this.liters,
      updatedBy: updatedBy ?? this.updatedBy,
    );
  }

  Map<String, dynamic> toJson() => {
        'status': status.name,
        'liters': liters,
        'updatedBy': updatedBy,
      };

  factory SlotEntry.fromJson(Map<String, dynamic> json) {
    final statusName = json['status']?.toString() ?? 'none';
    final matched = SlotStatus.values.firstWhere(
      (s) => s.name == statusName,
      orElse: () => SlotStatus.none,
    );
    return SlotEntry(
      status: matched,
      liters: (json['liters'] as num?)?.toDouble() ?? 0.0,
      updatedBy: json['updatedBy']?.toString(),
    );
  }
}

class DayHouseRecord {
  final SlotEntry morning;
  final SlotEntry evening;
  final SlotEntry night;

  const DayHouseRecord({
    this.morning = const SlotEntry(),
    this.evening = const SlotEntry(),
    this.night = const SlotEntry(),
  });

  DayHouseRecord copyWith({
    SlotEntry? morning,
    SlotEntry? evening,
    SlotEntry? night,
  }) {
    return DayHouseRecord(
      morning: morning ?? this.morning,
      evening: evening ?? this.evening,
      night: night ?? this.night,
    );
  }

  Map<String, dynamic> toJson() => {
        'morning': morning.toJson(),
        'evening': evening.toJson(),
        'night': night.toJson(),
      };

  factory DayHouseRecord.fromJson(Map<String, dynamic> json) => DayHouseRecord(
        morning: json['morning'] is Map
            ? SlotEntry.fromJson(Map<String, dynamic>.from(json['morning']))
            : const SlotEntry(),
        evening: json['evening'] is Map
            ? SlotEntry.fromJson(Map<String, dynamic>.from(json['evening']))
            : const SlotEntry(),
        night: json['night'] is Map
            ? SlotEntry.fromJson(Map<String, dynamic>.from(json['night']))
            : const SlotEntry(),
      );
}

class ActivityLogEntry {
  final String id;
  final DateTime timestamp;
  final String category;
  final String badgeText;
  final String title;
  final String subtitle;
  final String? houseId;
  final String ownerId;
  final Map<String, Map<String, dynamic>>? undoSnapshot;

  const ActivityLogEntry({
    required this.id,
    required this.timestamp,
    required this.category,
    required this.badgeText,
    required this.title,
    required this.subtitle,
    this.houseId,
    this.ownerId = 'GAUT_01',
    this.undoSnapshot,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'timestamp': timestamp.toIso8601String(),
        'category': category,
        'badgeText': badgeText,
        'title': title,
        'subtitle': subtitle,
        'houseId': houseId,
        'ownerId': ownerId,
        'undoSnapshot': undoSnapshot,
      };

  factory ActivityLogEntry.fromJson(Map<String, dynamic> json) {
    Map<String, Map<String, dynamic>>? parsedSnap;
    if (json['undoSnapshot'] is Map) {
      final rawSnap = Map<String, dynamic>.from(json['undoSnapshot'] as Map);
      parsedSnap = rawSnap.map((dateKey, innerVal) {
        final innerMap = Map<String, dynamic>.from(innerVal as Map);
        return MapEntry(
          dateKey,
          innerMap.map(
            (houseId, recVal) =>
                MapEntry(houseId, Map<String, dynamic>.from(recVal as Map)),
          ),
        );
      });
    }
    return ActivityLogEntry(
      id: json['id']?.toString() ?? '',
      timestamp:
          DateTime.tryParse(json['timestamp']?.toString() ?? '') ?? DateTime.now(),
      category: json['category']?.toString() ?? 'status',
      badgeText: json['badgeText']?.toString() ?? 'UPDATE',
      title: json['title']?.toString() ?? '',
      subtitle: json['subtitle']?.toString() ?? '',
      houseId: json['houseId']?.toString(),
      ownerId: json['ownerId']?.toString() ?? 'GAUT_01',
      undoSnapshot: parsedSnap,
    );
  }
}

class _ParsedVoicePlan {
  final String originalCommand;
  final HouseCustomer targetHouse;
  final DateTime startDate;
  final DateTime endDate;
  final DateTime resumeDate;
  final int daysCount;
  final String actionSummary;
  final String spokenConfirmation;
  final bool isNoMilk;
  final bool isAdditive;
  final bool markDelivered;
  final SlotType? targetSlot;
  final double? parsedLiters;
  final Map<String, DayHouseRecord> plannedRecordsByDateKey;

  const _ParsedVoicePlan({
    required this.originalCommand,
    required this.targetHouse,
    required this.startDate,
    required this.endDate,
    required this.resumeDate,
    required this.daysCount,
    required this.actionSummary,
    required this.spokenConfirmation,
    required this.isNoMilk,
    required this.isAdditive,
    required this.markDelivered,
    required this.targetSlot,
    required this.parsedLiters,
    required this.plannedRecordsByDateKey,
  });
}

class _CowMilkBadge extends StatelessWidget {
  final double size;

  const _CowMilkBadge({this.size = 44});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.05),
      decoration: BoxDecoration(
        color: const Color(0xFFF3ECE0),
        borderRadius: BorderRadius.circular(size * 0.25),
        border: Border.all(color: _warmBorder, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x141E293B),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.20),
        child: Image.asset(
          _appLogoAssetPath,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => CustomPaint(
            painter: _FallbackCowMilkPainter(),
            size: Size.square(size * 0.90),
          ),
        ),
      ),
    );
  }
}

class _FallbackCowMilkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    const brownStroke = Color(0xFF5A3E36);
    const brownPatch = Color(0xFF8C6B5D);
    const pinkSnout = Color(0xFFF3B7BA);
    const earInnerPink = Color(0xFFF5C9C9);
    const hornYellow = Color(0xFFFDE49E);
    const bottleBlue = Color(0xFF426E8C);
    const bottleGlass = Color(0xFFDCEBF7);

    final stroke = Paint()
      ..color = brownStroke
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.036
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final leftHorn = Path()
      ..moveTo(w * 0.27, h * 0.30)
      ..quadraticBezierTo(w * 0.21, h * 0.16, w * 0.28, h * 0.14)
      ..quadraticBezierTo(w * 0.33, h * 0.19, w * 0.33, h * 0.28)
      ..close();
    canvas.drawPath(leftHorn, Paint()..color = hornYellow);
    canvas.drawPath(leftHorn, stroke);

    final rightHorn = Path()
      ..moveTo(w * 0.51, h * 0.28)
      ..quadraticBezierTo(w * 0.51, h * 0.19, w * 0.56, h * 0.14)
      ..quadraticBezierTo(w * 0.63, h * 0.16, w * 0.57, h * 0.30)
      ..close();
    canvas.drawPath(rightHorn, Paint()..color = hornYellow);
    canvas.drawPath(rightHorn, stroke);

    final leftEarOuter = Path()
      ..moveTo(w * 0.23, h * 0.33)
      ..quadraticBezierTo(w * 0.08, h * 0.31, w * 0.09, h * 0.38)
      ..quadraticBezierTo(w * 0.12, h * 0.46, w * 0.22, h * 0.43)
      ..close();
    canvas.drawPath(leftEarOuter, Paint()..color = brownPatch);
    canvas.drawPath(leftEarOuter, stroke);

    final leftEarInner = Path()
      ..moveTo(w * 0.21, h * 0.36)
      ..quadraticBezierTo(w * 0.13, h * 0.35, w * 0.13, h * 0.38)
      ..quadraticBezierTo(w * 0.15, h * 0.42, w * 0.21, h * 0.40)
      ..close();
    canvas.drawPath(leftEarInner, Paint()..color = earInnerPink);

    final rightEarOuter = Path()
      ..moveTo(w * 0.61, h * 0.33)
      ..quadraticBezierTo(w * 0.76, h * 0.31, w * 0.75, h * 0.38)
      ..quadraticBezierTo(w * 0.72, h * 0.46, w * 0.62, h * 0.43)
      ..close();
    canvas.drawPath(rightEarOuter, Paint()..color = brownPatch);
    canvas.drawPath(rightEarOuter, stroke);

    final rightEarInner = Path()
      ..moveTo(w * 0.63, h * 0.36)
      ..quadraticBezierTo(w * 0.71, h * 0.35, w * 0.71, h * 0.38)
      ..quadraticBezierTo(w * 0.69, h * 0.42, w * 0.63, h * 0.40)
      ..close();
    canvas.drawPath(rightEarInner, Paint()..color = earInnerPink);

    final headPath = Path()
      ..moveTo(w * 0.25, h * 0.31)
      ..quadraticBezierTo(w * 0.42, h * 0.23, w * 0.59, h * 0.31)
      ..quadraticBezierTo(w * 0.64, h * 0.47, w * 0.61, h * 0.62)
      ..quadraticBezierTo(w * 0.42, h * 0.72, w * 0.23, h * 0.62)
      ..quadraticBezierTo(w * 0.20, h * 0.47, w * 0.25, h * 0.31)
      ..close();

    canvas.save();
    canvas.clipPath(headPath);
    canvas.drawPath(headPath, Paint()..color = const Color(0xFFFFFDF9));

    final patchPath = Path()
      ..moveTo(w * 0.46, h * 0.24)
      ..quadraticBezierTo(w * 0.66, h * 0.26, w * 0.66, h * 0.56)
      ..quadraticBezierTo(w * 0.51, h * 0.57, w * 0.46, h * 0.44)
      ..quadraticBezierTo(w * 0.44, h * 0.33, w * 0.46, h * 0.24)
      ..close();
    canvas.drawPath(patchPath, Paint()..color = brownPatch);
    canvas.restore();

    canvas.drawPath(headPath, stroke);

    final eyePaint = Paint()..color = brownStroke;
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(w * 0.33, h * 0.44),
          width: w * 0.042,
          height: h * 0.058),
      eyePaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(w * 0.52, h * 0.44),
          width: w * 0.042,
          height: h * 0.058),
      eyePaint,
    );

    final snoutRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.21, h * 0.52, w * 0.42, h * 0.24),
      Radius.circular(w * 0.12),
    );
    canvas.drawRRect(snoutRect, Paint()..color = pinkSnout);
    canvas.drawRRect(snoutRect, stroke);

    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(w * 0.34, h * 0.61),
          width: w * 0.032,
          height: h * 0.044),
      eyePaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(w * 0.50, h * 0.61),
          width: w * 0.032,
          height: h * 0.044),
      eyePaint,
    );
    canvas.drawArc(
      Rect.fromLTWH(w * 0.35, h * 0.64, w * 0.14, h * 0.07),
      0.15,
      2.84,
      false,
      stroke,
    );

    final bottleStroke = Paint()
      ..color = bottleBlue
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.034
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final bottleBody = Path()
      ..moveTo(w * 0.66, h * 0.52)
      ..lineTo(w * 0.78, h * 0.52)
      ..lineTo(w * 0.78, h * 0.56)
      ..quadraticBezierTo(w * 0.83, h * 0.59, w * 0.83, h * 0.64)
      ..lineTo(w * 0.83, h * 0.81)
      ..quadraticBezierTo(w * 0.83, h * 0.85, w * 0.79, h * 0.85)
      ..lineTo(w * 0.65, h * 0.85)
      ..quadraticBezierTo(w * 0.61, h * 0.85, w * 0.61, h * 0.81)
      ..lineTo(w * 0.61, h * 0.64)
      ..quadraticBezierTo(w * 0.61, h * 0.59, w * 0.66, h * 0.56)
      ..close();

    canvas.drawPath(bottleBody, Paint()..color = bottleGlass);
    final milkFill = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.635, h * 0.65, w * 0.17, h * 0.175),
      Radius.circular(w * 0.025),
    );
    canvas.drawRRect(milkFill, Paint()..color = const Color(0xFFFFFDF9));
    canvas.drawPath(bottleBody, bottleStroke);

    final capRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.645, h * 0.475, w * 0.15, h * 0.045),
      Radius.circular(w * 0.018),
    );
    canvas.drawRRect(capRect, Paint()..color = bottleGlass);
    canvas.drawRRect(capRect, bottleStroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CowThemeBackground extends StatelessWidget {
  final Widget child;

  const _CowThemeBackground({required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(painter: _CreamWavePatternPainter()),
        ),
        child,
      ],
    );
  }
}

class _CreamWavePatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = _creamBg,
    );

    final softWaveFill = Paint()
      ..color = const Color(0xFFF2EAD8).withValues(alpha: 0.62)
      ..style = PaintingStyle.fill;

    final subtleCurveStroke = Paint()
      ..color = const Color(0xFFE5DAC2).withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25;

    final dairyAccent = Paint()
      ..color = const Color(0xFFE7DEC8).withValues(alpha: 0.70)
      ..style = PaintingStyle.fill;

    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(size.width * 0.24, 0)
        ..cubicTo(
          size.width * 0.16,
          size.height * 0.24,
          size.width * 0.28,
          size.height * 0.52,
          size.width * 0.14,
          size.height,
        )
        ..lineTo(0, size.height)
        ..close(),
      softWaveFill,
    );

    canvas.drawPath(
      Path()
        ..moveTo(size.width * 0.26, 0)
        ..cubicTo(
          size.width * 0.19,
          size.height * 0.26,
          size.width * 0.31,
          size.height * 0.54,
          size.width * 0.18,
          size.height,
        ),
      subtleCurveStroke,
    );

    canvas.drawPath(
      Path()
        ..moveTo(size.width, 0)
        ..lineTo(size.width * 0.76, 0)
        ..cubicTo(
          size.width * 0.84,
          size.height * 0.28,
          size.width * 0.72,
          size.height * 0.58,
          size.width * 0.86,
          size.height,
        )
        ..lineTo(size.width, size.height)
        ..close(),
      softWaveFill,
    );

    canvas.drawPath(
      Path()
        ..moveTo(size.width * 0.74, 0)
        ..cubicTo(
          size.width * 0.81,
          size.height * 0.30,
          size.width * 0.69,
          size.height * 0.60,
          size.width * 0.82,
          size.height,
        ),
      subtleCurveStroke,
    );

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.08, size.height * 0.22),
        width: size.width * 0.09,
        height: size.height * 0.07,
      ),
      dairyAccent,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.91, size.height * 0.74),
        width: size.width * 0.10,
        height: size.height * 0.08,
      ),
      dairyAccent,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class MilkRouteHomePage extends StatefulWidget {
  const MilkRouteHomePage({super.key});

  @override
  State<MilkRouteHomePage> createState() => _MilkRouteHomePageState();
}

class _MilkRouteHomePageState extends State<MilkRouteHomePage> {
  int _navIndex = 0;
  DateTime _selectedDate = DateTime.now();
  DateTime _calendarMonth = DateTime(DateTime.now().year, DateTime.now().month);
  String _timetableFilter = 'all';

  bool _ownerSignedIn = false;
  bool _isNewUserLogMode = false;
  bool _obscurePassword = true;
  bool _rememberOwnerId = true;
  bool _agreeNewUserPolicy = true;
  String _ownerLoginId = 'GAUT_01';
  String? _authError;

  Map<String, String> _registeredUsers = {'GAUT_01': 'milk123'};

  final TextEditingController _loginUserIdCtrl =
      TextEditingController(text: 'GAUT_01');
  final TextEditingController _loginPasswordCtrl = TextEditingController();
  final TextEditingController _newUserIdCtrl = TextEditingController();
  final TextEditingController _newUserPassCtrl = TextEditingController();
  final TextEditingController _confirmNewUserPassCtrl = TextEditingController();
  final TextEditingController _commandCtrl = TextEditingController();
  final TextEditingController _logSearchCtrl = TextEditingController();
  final TextEditingController _houseSearchCtrl = TextEditingController();

  List<HouseCustomer> _houses = [];
  Map<String, Map<String, DayHouseRecord>> _recordsByDate = {};
  List<ActivityLogEntry> _activityLogs = [];
  Map<String, String> _tomorrowVoiceMarks = {};

  String _logCategoryFilter = 'all';
  String _logSearchQuery = '';
  String _houseSearchQuery = '';

  late final stt.SpeechToText _speech;
  late final FlutterTts _tts;
  bool _ttsReady = false;
  bool _speechAvailable = false;
  bool _isListening = false;
  String _selectedVoiceLang = 'en_IN';
  String? _activeLocaleId = 'en_IN';

  bool _isSaving = false;
  bool _pendingSave = false;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _tts = FlutterTts();
    _initTts();
    _initAll();
  }

  Future<void> _initTts() async {
    try {
      await _tts.setSpeechRate(0.46);
      await _tts.setPitch(0.95);
      await _tts.awaitSpeakCompletion(true);
      _ttsReady = true;
    } catch (_) {
      _ttsReady = false;
    }
  }

  Future<String> _resolveBestLocale(
    String voiceLang, {
    bool forTts = false,
  }) async {
    final candidates = _localeCandidatesByVoiceLang[voiceLang] ?? [voiceLang];
    try {
      if (forTts) {
        final rawVoices = await _tts.getVoices;
        if (rawVoices is List) {
          for (final cand in candidates) {
            final norm = cand.replaceAll('_', '-').toLowerCase();
            final prefix = norm.split('-').first;
            for (final v in rawVoices) {
              if (v is! Map) continue;
              final loc = (v['locale']?.toString() ?? '')
                  .replaceAll('_', '-')
                  .toLowerCase();
              if (loc == norm || loc.startsWith('$prefix-')) {
                return v['locale']!.toString();
              }
            }
          }
        }
      } else {
        final locales = await _speech.locales();
        for (final cand in candidates) {
          final norm = cand.replaceAll('-', '_').toLowerCase();
          final prefix = norm.split('_').first;
          for (final loc in locales) {
            final idNorm = loc.localeId.replaceAll('-', '_').toLowerCase();
            if (idNorm == norm || idNorm.startsWith('${prefix}_')) {
              return loc.localeId;
            }
          }
        }
      }
    } catch (_) {}
    return forTts ? candidates.first.replaceAll('_', '-') : candidates.first;
  }

  Future<void> _applyVoiceGenderForLang(String voiceLang) async {
    final isEnglishMale = voiceLang == 'en_IN';
    final resolvedLocale = await _resolveBestLocale(voiceLang, forTts: true);
    await _tts.setLanguage(resolvedLocale);
    await _tts.setPitch(isEnglishMale ? 0.92 : 1.12);
    await _tts.setSpeechRate(0.46);

    try {
      final rawVoices = await _tts.getVoices;
      if (rawVoices is List) {
        final targetNorm = resolvedLocale.replaceAll('_', '-').toLowerCase();
        final langPrefix = targetNorm.split('-').first;
        Map<String, String>? genderMatch;
        Map<String, String>? anyLocaleMatch;

        for (final v in rawVoices) {
          if (v is! Map) continue;
          final map = v.map((k, val) => MapEntry(k.toString(), val.toString()));
          final vLocale =
              (map['locale'] ?? '').replaceAll('_', '-').toLowerCase();
          final vName = (map['name'] ?? '').toLowerCase();
          final vGender = (map['gender'] ?? '').toLowerCase();

          if (vLocale == targetNorm ||
              vLocale.startsWith('$langPrefix-') ||
              vLocale == langPrefix) {
            anyLocaleMatch ??= map;
            if (isEnglishMale) {
              if (vGender == 'male' ||
                  (!vName.contains('female') &&
                      (vName.contains('male') ||
                          vName.contains('man') ||
                          vName.contains('m0') ||
                          vName.contains('rishi') ||
                          vName.contains('prabhat') ||
                          vName.contains('daniel') ||
                          vName.contains('david') ||
                          vName.contains('en-in-x-end') ||
                          vName.contains('en-in-x-ene') ||
                          vName.contains('en-us-x-iom') ||
                          vName.contains('en-us-x-tpd')))) {
                genderMatch = map;
                break;
              }
            } else {
              if (vGender == 'female' ||
                  vName.contains('female') ||
                  vName.contains('woman') ||
                  vName.contains('f0') ||
                  vName.contains('sangeeta') ||
                  vName.contains('kavya') ||
                  vName.contains('veena') ||
                  vName.contains('shruti') ||
                  vName.contains('pallavi') ||
                  vName.contains('smita') ||
                  vName.contains('ta-in-x-')) {
                genderMatch = map;
                break;
              }
            }
          }
        }

        final chosen = genderMatch ?? anyLocaleMatch;
        if (chosen != null &&
            (chosen['name'] ?? '').isNotEmpty &&
            (chosen['locale'] ?? '').isNotEmpty) {
          await _tts.setVoice({
            'name': chosen['name']!,
            'locale': chosen['locale']!,
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _speakConfirmationInSelectedLanguage(
    String spokenText, {
    String? voiceLang,
  }) async {
    if (spokenText.trim().isEmpty) return;
    final langKey = voiceLang ?? _selectedVoiceLang;
    try {
      if (!_ttsReady) {
        await _initTts();
      }
      await _tts.stop();
      await _applyVoiceGenderForLang(langKey);
      await _tts.speak(spokenText);
    } catch (_) {}
  }

  @override
  void dispose() {
    _tts.stop();
    _loginUserIdCtrl.dispose();
    _loginPasswordCtrl.dispose();
    _newUserIdCtrl.dispose();
    _newUserPassCtrl.dispose();
    _confirmNewUserPassCtrl.dispose();
    _commandCtrl.dispose();
    _logSearchCtrl.dispose();
    _houseSearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _initAll() async {
    await _loadSavedData();
    await _ensureMicReady();
  }

  Color _dotColorForHouse(HouseCustomer h) {
    final idx = _houses.indexWhere((item) => item.id == h.id);
    final safeIdx = idx >= 0 ? idx : h.id.hashCode.abs();
    return _personDotPalette[safeIdx % _personDotPalette.length];
  }

  String _dateKey(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  HouseCustomer? _findHouseById(String? id) {
    if (id == null) return null;
    for (final h in _houses) {
      if (h.id == id) return h;
    }
    return null;
  }

  bool _isGenericMapsHome(String value) {
    final v = value.trim().toLowerCase();
    return v.isEmpty ||
        v == 'https://www.google.com/maps' ||
        v == 'http://www.google.com/maps' ||
        v == 'https://www.google.com/maps/' ||
        v == 'https://maps.google.com';
  }

  String _resolveIndividualLocationUrl({
    required String savedMapLink,
    required String routeAddress,
    String? doorNo,
    String? customerName,
  }) {
    final mapTrimmed = savedMapLink.trim();
    if (!_isGenericMapsHome(mapTrimmed)) {
      if (mapTrimmed.startsWith('http://') ||
          mapTrimmed.startsWith('https://')) {
        return mapTrimmed;
      }
      return 'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(mapTrimmed)}';
    }

    final addrTrimmed = routeAddress.trim();
    if (addrTrimmed.isNotEmpty) {
      if (addrTrimmed.startsWith('http://') ||
          addrTrimmed.startsWith('https://')) {
        return addrTrimmed;
      }
      return 'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(addrTrimmed)}';
    }

    final fallbackParts = [
      if (doorNo != null && doorNo.trim().isNotEmpty) 'Door ${doorNo.trim()}',
      if (customerName != null && customerName.trim().isNotEmpty)
        customerName.trim(),
    ];
    if (fallbackParts.isNotEmpty) {
      return 'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(fallbackParts.join(', '))}';
    }

    return 'https://www.google.com/maps';
  }

  String _googleMapsUrlForHouse(
    HouseCustomer house, {
    String? overrideMapLink,
    String? overrideAddress,
  }) {
    return _resolveIndividualLocationUrl(
      savedMapLink: overrideMapLink ?? house.googleMapUrl,
      routeAddress: overrideAddress ?? house.routeAddress,
      doorNo: house.doorNo,
      customerName: house.name,
    );
  }

  Future<void> _launchMapsUrl(String mapUrl) async {
    final baseLink =
        mapUrl.trim().isNotEmpty ? mapUrl.trim() : 'https://www.google.com/maps';
    final uri = Uri.parse(baseLink);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _openRouteInGoogleMap(
    HouseCustomer house, {
    String? overrideMapLink,
    String? overrideAddress,
  }) async {
    final mapUrl = _googleMapsUrlForHouse(
      house,
      overrideMapLink: overrideMapLink,
      overrideAddress: overrideAddress,
    );
    await _launchMapsUrl(mapUrl);
  }

  Future<void> _loadSavedData() async {
    final prefs = await SharedPreferences.getInstance();

    final savedOwnerId = prefs.getString(_ownerIdKey);
    final savedSession = prefs.getBool(_ownerSessionKey);
    final savedUsersRaw = prefs.getString(_usersMapKey);
    final savedLang = prefs.getString(_voiceLangKey);
    final savedMarksRaw = prefs.getString(_tomorrowVoiceMarksKey);

    if (savedLang != null && _voiceLangLabels.containsKey(savedLang)) {
      _selectedVoiceLang = savedLang;
      _activeLocaleId = savedLang;
    }

    if (savedMarksRaw != null && savedMarksRaw.isNotEmpty) {
      final decodedMarks = Map<String, dynamic>.from(jsonDecode(savedMarksRaw));
      _tomorrowVoiceMarks =
          decodedMarks.map((k, v) => MapEntry(k, v.toString()));
    }

    if (savedUsersRaw != null && savedUsersRaw.isNotEmpty) {
      final decoded = Map<String, dynamic>.from(jsonDecode(savedUsersRaw));
      _registeredUsers = decoded.map(
        (k, v) => MapEntry(k.toUpperCase(), v.toString()),
      );
    }
    _registeredUsers.putIfAbsent('GAUT_01', () => 'milk123');

    if (savedOwnerId != null && savedOwnerId.trim().isNotEmpty) {
      _ownerLoginId = savedOwnerId.trim().toUpperCase();
      _loginUserIdCtrl.text = _ownerLoginId;
    }

    final housesRaw = prefs.getString(_housesKey);
    if (housesRaw != null && housesRaw.isNotEmpty) {
      final list = jsonDecode(housesRaw) as List<dynamic>;
      _houses = list
          .map((e) => HouseCustomer.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } else {
      _houses = [];
    }

    final recordsRaw = prefs.getString(_recordsKey);
    if (recordsRaw != null && recordsRaw.isNotEmpty) {
      final outer = Map<String, dynamic>.from(jsonDecode(recordsRaw));
      _recordsByDate = outer.map((dateStr, innerVal) {
        final inner = Map<String, dynamic>.from(innerVal as Map);
        return MapEntry(
          dateStr,
          inner.map(
            (houseId, recVal) => MapEntry(
              houseId,
              DayHouseRecord.fromJson(Map<String, dynamic>.from(recVal as Map)),
            ),
          ),
        );
      });
    } else {
      _recordsByDate = {};
    }

    final logsRaw = prefs.getString(_activityLogKey);
    if (logsRaw != null && logsRaw.isNotEmpty) {
      final list = jsonDecode(logsRaw) as List<dynamic>;
      _activityLogs = list
          .map((e) => ActivityLogEntry.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } else {
      _activityLogs = [];
    }

    if (!mounted) return;
    setState(() {
      _ownerSignedIn = savedSession ?? false;
    });
  }

  Future<void> _resetAllFreshData() async {
    setState(() {
      _houses = [];
      _recordsByDate = {};
      _activityLogs = [];
      _tomorrowVoiceMarks = {};
    });
    await _persistAll();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('All houses & entries cleared. Ready for fresh entry.'),
      ),
    );
  }

  Future<void> _persistAll() async {
    if (_isSaving) {
      _pendingSave = true;
      return;
    }
    _isSaving = true;
    try {
      do {
        _pendingSave = false;
        final prefs = await SharedPreferences.getInstance();
        if (_rememberOwnerId) {
          await prefs.setString(_ownerIdKey, _ownerLoginId);
        } else {
          await prefs.setString(_ownerIdKey, 'GAUT_01');
        }
        await prefs.setBool(_ownerSessionKey, _ownerSignedIn);
        await prefs.setString(_voiceLangKey, _selectedVoiceLang);
        await prefs.setString(
            _tomorrowVoiceMarksKey, jsonEncode(_tomorrowVoiceMarks));
        await prefs.setString(_usersMapKey, jsonEncode(_registeredUsers));
        await prefs.setString(
          _housesKey,
          jsonEncode(_houses.map((e) => e.toJson()).toList()),
        );
        final encodedRecords = _recordsByDate.map(
          (dateStr, inner) => MapEntry(
            dateStr,
            inner.map((houseId, rec) => MapEntry(houseId, rec.toJson())),
          ),
        );
        await prefs.setString(_recordsKey, jsonEncode(encodedRecords));
        await prefs.setString(
          _activityLogKey,
          jsonEncode(_activityLogs.map((e) => e.toJson()).toList()),
        );
      } while (_pendingSave);
    } finally {
      _isSaving = false;
    }
  }

  Future<void> _recordActivity({
    required String category,
    required String badgeText,
    required String title,
    required String subtitle,
    String? houseId,
    Map<String, Map<String, dynamic>>? undoSnapshot,
  }) async {
    final entry = ActivityLogEntry(
      id: 'log_${DateTime.now().millisecondsSinceEpoch}',
      timestamp: DateTime.now(),
      category: category,
      badgeText: badgeText,
      title: title,
      subtitle: subtitle,
      houseId: houseId,
      ownerId: _ownerLoginId,
      undoSnapshot: undoSnapshot,
    );
    setState(() {
      _activityLogs.insert(0, entry);
      if (_activityLogs.length > 300) {
        _activityLogs = _activityLogs.sublist(0, 300);
      }
    });
    await _persistAll();
  }

  Future<void> _handleOwnerSignIn() async {
    final id = _loginUserIdCtrl.text.trim().toUpperCase();
    final pass = _loginPasswordCtrl.text;

    if (id.isEmpty || pass.isEmpty) {
      setState(() => _authError = 'Please enter both User ID and Password.');
      return;
    }

    final expectedPass = _registeredUsers[id];
    if (expectedPass == null || expectedPass != pass) {
      setState(() => _authError = 'Invalid User ID or Password.');
      return;
    }

    setState(() {
      _ownerLoginId = id;
      _ownerSignedIn = true;
      _authError = null;
      _loginPasswordCtrl.clear();
    });

    await _recordActivity(
      category: 'owner',
      badgeText: 'OWNER LOGIN',
      title: 'Signed in as $id',
      subtitle: 'Authorized session started',
    );
  }

  Future<void> _handleRegisterNewUserLog() async {
    final newId = _newUserIdCtrl.text.trim().toUpperCase();
    final pass = _newUserPassCtrl.text;
    final confirm = _confirmNewUserPassCtrl.text;

    if (newId.isEmpty || pass.isEmpty) {
      setState(() => _authError = 'Enter a New User ID and Password.');
      return;
    }
    if (pass.length < 4) {
      setState(() => _authError = 'Password must be at least 4 characters.');
      return;
    }
    if (pass != confirm) {
      setState(() => _authError = 'Passwords do not match.');
      return;
    }
    if (!_agreeNewUserPolicy) {
      setState(
          () => _authError = 'Please agree to Terms of Use & Access Policy.');
      return;
    }
    if (_registeredUsers.containsKey(newId)) {
      setState(() => _authError = 'User ID "$newId" already exists.');
      return;
    }

    _registeredUsers[newId] = pass;

    setState(() {
      _ownerLoginId = newId;
      _loginUserIdCtrl.text = newId;
      _ownerSignedIn = true;
      _isNewUserLogMode = false;
      _authError = null;
      _newUserIdCtrl.clear();
      _newUserPassCtrl.clear();
      _confirmNewUserPassCtrl.clear();
    });

    await _recordActivity(
      category: 'owner',
      badgeText: 'NEW USER LOG',
      title: 'Created & signed in as $newId',
      subtitle: 'New user log credentials registered',
    );
  }

  Future<void> _signOutOwnerSession() async {
    await _recordActivity(
      category: 'owner',
      badgeText: 'SIGN OUT',
      title: 'Signed out from $_ownerLoginId',
      subtitle: 'Session locked',
    );
    if (!mounted) return;
    setState(() {
      _ownerSignedIn = false;
      _isNewUserLogMode = false;
      _authError = null;
    });
    await _persistAll();
  }

  Future<void> _openChangePasswordDialog() async {
    final newPassCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _milkCard,
        title: Text('Update Password ($_ownerLoginId)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: newPassCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'New Password'),
            ),
            TextField(
              controller: confirmCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Confirm Password'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _emerald),
            onPressed: () async {
              final p1 = newPassCtrl.text;
              final p2 = confirmCtrl.text;
              if (p1.length < 4 || p1 != p2) return;
              _registeredUsers[_ownerLoginId] = p1;
              await _recordActivity(
                category: 'owner',
                badgeText: 'PASSWORD UPDATED',
                title: 'Password updated for $_ownerLoginId',
                subtitle: 'Owner credentials updated',
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save Password'),
          ),
        ],
      ),
    );
  }

  Future<void> _openOwnerAccountDialog() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _milkCard,
        title: const Text('Owner Session & Users'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Active Login ID: $_ownerLoginId',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Registered User IDs: ${_registeredUsers.keys.join(', ')}',
              style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFB91C1C),
                side: const BorderSide(color: Color(0xFFFCA5A5)),
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                await _resetAllFreshData();
              },
              icon: const Icon(Icons.delete_sweep_outlined, size: 16),
              label: const Text('Clear All Houses & Logs (Fresh Start)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _openChangePasswordDialog();
            },
            child: const Text('Change Password'),
          ),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _ownerSignedIn = false;
                _isNewUserLogMode = true;
                _authError = null;
              });
            },
            icon: const Icon(Icons.person_add_outlined, size: 16),
            label: const Text('New User Log'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: _emerald),
            onPressed: () async {
              Navigator.pop(ctx);
              await _signOutOwnerSession();
            },
            icon: const Icon(Icons.logout, size: 16),
            label: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }

  DayHouseRecord _buildRecordForPreset(
    HouseCustomer h,
    PlanPreset preset,
  ) {
    double mL = h.defaultMorningL;
    double eL = h.defaultEveningL;
    double nL = h.defaultNightL;

    switch (preset) {
      case PlanPreset.defaultPlan:
        break;
      case PlanPreset.extraHalfL:
        mL = mL > 0 ? mL + 0.5 : 1.5;
        break;
      case PlanPreset.extraOneL:
        mL = mL > 0 ? mL + 1.0 : 2.0;
        break;
      case PlanPreset.lessHalfL:
        mL = 0.5;
        eL = 0.0;
        nL = 0.0;
        break;
      case PlanPreset.extraTwoL:
        mL = 2.0;
        eL = 0.0;
        nL = 0.0;
        break;
      case PlanPreset.morningOnly:
        mL = mL > 0 ? mL : 1.0;
        eL = 0.0;
        nL = 0.0;
        break;
      case PlanPreset.eveningOnly:
        mL = 0.0;
        eL = eL > 0 ? eL : 1.0;
        nL = 0.0;
        break;
      case PlanPreset.nightOnly:
        mL = 0.0;
        eL = 0.0;
        nL = nL > 0 ? nL : 1.0;
        break;
      case PlanPreset.noMilk:
        return DayHouseRecord(
          morning: SlotEntry(
              status: SlotStatus.noMilk, liters: 0.0, updatedBy: _ownerLoginId),
          evening: SlotEntry(
              status: SlotStatus.noMilk, liters: 0.0, updatedBy: _ownerLoginId),
          night: SlotEntry(
              status: SlotStatus.noMilk, liters: 0.0, updatedBy: _ownerLoginId),
        );
    }

    return DayHouseRecord(
      morning: mL > 0
          ? SlotEntry(
              status: SlotStatus.pending, liters: mL, updatedBy: _ownerLoginId)
          : const SlotEntry(),
      evening: eL > 0
          ? SlotEntry(
              status: SlotStatus.pending, liters: eL, updatedBy: _ownerLoginId)
          : const SlotEntry(),
      night: nL > 0
          ? SlotEntry(
              status: SlotStatus.pending, liters: nL, updatedBy: _ownerLoginId)
          : const SlotEntry(),
    );
  }

  String _presetLabel(PlanPreset preset) {
    switch (preset) {
      case PlanPreset.defaultPlan:
        return 'Default Plan';
      case PlanPreset.noMilk:
        return 'No Milk';
      case PlanPreset.morningOnly:
        return 'Morning Only';
      case PlanPreset.eveningOnly:
        return 'Evening Only';
      case PlanPreset.nightOnly:
        return 'Night Only';
      case PlanPreset.extraHalfL:
        return '+0.5L Extra';
      case PlanPreset.extraOneL:
        return '+1L Extra';
      case PlanPreset.lessHalfL:
        return 'Less <1L (0.5L)';
      case PlanPreset.extraTwoL:
        return 'Extra Milk (2L)';
    }
  }

  bool _isExtraOrModifiedRecord(HouseCustomer h, DayHouseRecord rec) {
    double activeL = 0;
    if (rec.morning.status == SlotStatus.pending ||
        rec.morning.status == SlotStatus.delivered) {
      activeL += rec.morning.liters;
    }
    if (rec.evening.status == SlotStatus.pending ||
        rec.evening.status == SlotStatus.delivered) {
      activeL += rec.evening.liters;
    }
    if (rec.night.status == SlotStatus.pending ||
        rec.night.status == SlotStatus.delivered) {
      activeL += rec.night.liters;
    }
    final baseL = h.defaultMorningL + h.defaultEveningL + h.defaultNightL;
    return activeL > baseL + 0.01;
  }

  bool _isLeaveOrNoMilkRecord(DayHouseRecord rec) {
    return rec.morning.status == SlotStatus.noMilk ||
        rec.evening.status == SlotStatus.noMilk ||
        rec.night.status == SlotStatus.noMilk;
  }

  bool _isMissedRecord(DayHouseRecord rec) {
    return rec.morning.status == SlotStatus.missed ||
        rec.evening.status == SlotStatus.missed ||
        rec.night.status == SlotStatus.missed;
  }

  List<String> _dayNoticesForDate(DateTime date) {
    final notices = <String>[];
    final k = _dateKey(date);
    final tmrwKey =
        _dateKey(_dateOnly(DateTime.now()).add(const Duration(days: 1)));

    if (k == tmrwKey && _tomorrowVoiceMarks.containsKey(k)) {
      notices.add('Tomorrow Voice Mark: ${_tomorrowVoiceMarks[k]}');
    }

    for (final h in _houses) {
      final rec = _effectiveRecordFor(h, date);
      final plan = h.activePlan;
      final dOnly = _dateOnly(date);
      final inCustomRange = plan != null &&
          !dOnly.isBefore(_dateOnly(plan.fromDate)) &&
          !dOnly.isAfter(_dateOnly(plan.toDate));

      if (_isLeaveOrNoMilkRecord(rec)) {
        notices.add(
            'Leave / No Milk: Door ${h.doorNo} (${h.name})${inCustomRange ? " · ${plan.label}" : ""}');
      } else if (_isMissedRecord(rec)) {
        notices.add('Missed: Door ${h.doorNo} (${h.name})');
      } else if (_isExtraOrModifiedRecord(h, rec) || inCustomRange) {
        final totL = (rec.morning.status == SlotStatus.pending ||
                    rec.morning.status == SlotStatus.delivered
                ? rec.morning.liters
                : 0.0) +
            (rec.evening.status == SlotStatus.pending ||
                    rec.evening.status == SlotStatus.delivered
                ? rec.evening.liters
                : 0.0) +
            (rec.night.status == SlotStatus.pending ||
                    rec.night.status == SlotStatus.delivered
                ? rec.night.liters
                : 0.0);
        notices.add(
            'Extra / Plan (${_fmtL(totL)}L): Door ${h.doorNo} (${h.name})${inCustomRange ? " · ${plan.label}" : ""}');
      }
    }
    return notices;
  }

  Future<void> _applyPersonCustomPlan({
    required HouseCustomer house,
    required PlanPreset preset,
    required DateTime fromDate,
    required DateTime toDate,
  }) async {
    final start = _dateOnly(fromDate);
    final end = toDate.isBefore(start) ? start : _dateOnly(toDate);
    final totalDays = end.difference(start).inDays + 1;
    final undoSnapshot = <String, Map<String, dynamic>>{};

    for (int i = 0; i < totalDays; i++) {
      final d = start.add(Duration(days: i));
      final k = _dateKey(d);
      final prev = _effectiveRecordFor(house, d);
      undoSnapshot[k] = {house.id: prev.toJson()};

      final nextRec = _buildRecordForPreset(house, preset);
      _recordsByDate.putIfAbsent(k, () => {});
      _recordsByDate[k]![house.id] = nextRec;
    }

    final planObj = preset == PlanPreset.defaultPlan
        ? null
        : CustomSchedulePlan(
            preset: preset,
            fromDate: start,
            toDate: end,
            label: _presetLabel(preset),
          );

    setState(() {
      final idx = _houses.indexWhere((h) => h.id == house.id);
      if (idx != -1) {
        _houses[idx] = _houses[idx].copyWith(
          activePlan: planObj,
          clearPlan: planObj == null,
        );
      }
    });

    await _recordActivity(
      category: 'future',
      badgeText: 'FUTURE PLAN',
      title:
          '${house.code} · Door ${house.doorNo} (${house.name}) → ${_presetLabel(preset)}',
      subtitle:
          'From ${_formatShortDate(start)} to ${_formatShortDate(end)} ($totalDays ${totalDays == 1 ? 'Day' : 'Days'})',
      houseId: house.id,
      undoSnapshot: undoSnapshot,
    );
  }

  DayHouseRecord _effectiveRecordFor(HouseCustomer h, DateTime date) {
    final key = _dateKey(date);
    final stored = _recordsByDate[key]?[h.id];
    if (stored != null) return stored;

    final plan = h.activePlan;
    final dOnly = _dateOnly(date);
    if (plan != null &&
        !dOnly.isBefore(_dateOnly(plan.fromDate)) &&
        !dOnly.isAfter(_dateOnly(plan.toDate))) {
      return _buildRecordForPreset(h, plan.preset);
    }

    return DayHouseRecord(
      morning: h.defaultMorningL > 0
          ? SlotEntry(
              status: SlotStatus.pending,
              liters: h.defaultMorningL,
              updatedBy: _ownerLoginId,
            )
          : const SlotEntry(),
      evening: h.defaultEveningL > 0
          ? SlotEntry(
              status: SlotStatus.pending,
              liters: h.defaultEveningL,
              updatedBy: _ownerLoginId,
            )
          : const SlotEntry(),
      night: h.defaultNightL > 0
          ? SlotEntry(
              status: SlotStatus.pending,
              liters: h.defaultNightL,
              updatedBy: _ownerLoginId,
            )
          : const SlotEntry(),
    );
  }

  Future<void> _cycleSlotOnSelectedDate(
      HouseCustomer house, SlotType slot) async {
    final key = _dateKey(_selectedDate);
    final currentRec = _effectiveRecordFor(house, _selectedDate);

    final snapshot = <String, Map<String, dynamic>>{
      key: {house.id: currentRec.toJson()},
    };

    SlotEntry currentSlot;
    double defaultL;
    switch (slot) {
      case SlotType.morning:
        currentSlot = currentRec.morning;
        defaultL = house.defaultMorningL > 0 ? house.defaultMorningL : 1.0;
        break;
      case SlotType.evening:
        currentSlot = currentRec.evening;
        defaultL = house.defaultEveningL > 0 ? house.defaultEveningL : 1.0;
        break;
      case SlotType.night:
        currentSlot = currentRec.night;
        defaultL = house.defaultNightL > 0 ? house.defaultNightL : 1.0;
        break;
    }

    final liters = currentSlot.liters > 0 ? currentSlot.liters : defaultL;
    SlotEntry nextSlot;
    switch (currentSlot.status) {
      case SlotStatus.none:
        nextSlot = SlotEntry(
          status: SlotStatus.pending,
          liters: liters,
          updatedBy: _ownerLoginId,
        );
        break;
      case SlotStatus.pending:
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Delivery requires customer token verification in the Staff dashboard.')),
          );
        }
        return;
      case SlotStatus.delivered:
        nextSlot = SlotEntry(
          status: SlotStatus.noMilk,
          liters: 0.0,
          updatedBy: _ownerLoginId,
        );
        break;
      case SlotStatus.noMilk:
        nextSlot = SlotEntry(
          status: SlotStatus.missed,
          liters: liters,
          updatedBy: _ownerLoginId,
        );
        break;
      case SlotStatus.missed:
        nextSlot = SlotEntry(
          status: SlotStatus.pending,
          liters: defaultL,
          updatedBy: _ownerLoginId,
        );
        break;
    }

    final updatedRec = currentRec.copyWith(
      morning: slot == SlotType.morning ? nextSlot : null,
      evening: slot == SlotType.evening ? nextSlot : null,
      night: slot == SlotType.night ? nextSlot : null,
    );

    setState(() {
      _recordsByDate.putIfAbsent(key, () => {});
      _recordsByDate[key]![house.id] = updatedRec;
    });

    final isDelivered = nextSlot.status == SlotStatus.delivered;
    final val = nextSlot.liters * house.ratePerLiter;
    await _recordActivity(
      category: isDelivered ? 'delivery' : 'status',
      badgeText: isDelivered ? 'DELIVERED' : 'STATUS CHANGE',
      title: isDelivered
          ? '${_slotLabel(slot)} ${_fmtL(nextSlot.liters)}L delivered · Rate ₹${house.ratePerLiter.toStringAsFixed(0)}/L · Value ₹${val.toStringAsFixed(0)}'
          : '${_slotLabel(slot)} marked: ${_statusLabel(nextSlot.status)}',
      subtitle:
          '${house.code} · ${house.doorNo} — ${house.name} (${_formatShortDate(_selectedDate)})',
      houseId: house.id,
      undoSnapshot: snapshot,
    );
  }

  String _normalizeSpokenNumbers(String input) {
    final map = <String, String>{
      'zero': '0',
      'half': '0.5',
      'one': '1',
      'two': '2',
      'three': '3',
      'four': '4',
      'five': '5',
      'six': '6',
      'seven': '7',
      'eight': '8',
      'nine': '9',
      'ten': '10',
      'fifteen': '15',
      'thirty': '30',
      'அரை': '0.5',
      'ஒன்று': '1',
      'ஒரு': '1',
      'இரண்டு': '2',
      'ரெண்டு': '2',
      'மூன்று': '3',
      'நான்கு': '4',
      'ஐந்து': '5',
      'ஆறு': '6',
      'ஏழு': '7',
      'எட்டு': '8',
      'ஒன்பது': '9',
      'பத்து': '10',
      'டெலிவரி': 'delivered',
      'வழங்கப்பட்டது': 'delivered',
      'கூடுதல்': 'add',
      'சேர்': 'add',
      'சேர்க்கவும்': 'add',
      'நாளை மறுநாள்': 'day after',
      'நாளை': 'tomorrow',
      'இன்று': 'today',
      'பால் வேண்டாம்': 'no milk',
      'வேண்டாம்': 'no milk',
      'காலை மட்டும்': 'morning only',
      'மாலை மட்டும்': 'evening only',
      'இரவு மட்டும்': 'night only',
      'காலை': 'morning',
      'மாலை': 'evening',
      'இரவு': 'night',
      'நாட்கள்': 'days',
      'நாள்': 'days',
      'லிட்டர்': 'liter',
      'கதவு': 'door',
      'అర': '0.5',
      'ఒకటి': '1',
      'ఒక': '1',
      'రెండు': '2',
      'మూడు': '3',
      'నాలుగు': '4',
      'ఐదు': '5',
      'ఆరు': '6',
      'ఏడు': '7',
      'ఎనిమిది': '8',
      'తొమ్మిది': '9',
      'పది': '10',
      'అదనంగా': 'add',
      'కలుపు': 'add',
      'కలపండి': 'add',
      'ఎల్లుండి': 'day after',
      'రేపు': 'tomorrow',
      'ఈరోజు': 'today',
      'పాలు వద్దు': 'no milk',
      'వద్దు': 'no milk',
      'ఉదయం మాత్రమే': 'morning only',
      'సాయంత్రం మాత్రమే': 'evening only',
      'రాత్రి మాత్రమే': 'night only',
      'ఉదయం': 'morning',
      'సాయంత్రం': 'evening',
      'రాత్రి': 'night',
      'రోజులు': 'days',
      'రోజు': 'days',
      'లీటర్': 'liter',
      'డోర్': 'door',
    };
    var out = input.toLowerCase();
    map.forEach((word, replacement) {
      out = out.replaceAll(word, ' $replacement ');
    });
    return out.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  Future<bool> _ensureMicReady({bool forceReinit = false}) async {
    if (_speechAvailable && !forceReinit) {
      _activeLocaleId = await _resolveBestLocale(_selectedVoiceLang,
          forTts: false);
      return true;
    }

    try {
      final ok = await _speech.initialize(
        onStatus: (status) {
          if (!mounted) return;
          setState(() {
            if (status == 'listening') {
              _isListening = true;
            } else if (status == 'done' || status == 'notListening') {
              _isListening = false;
            }
          });
        },
        onError: (_) {
          if (!mounted) return;
          setState(() {
            _isListening = false;
          });
        },
      );

      String localeId = _selectedVoiceLang;
      if (ok) {
        localeId = await _resolveBestLocale(_selectedVoiceLang, forTts: false);
      }

      if (mounted) {
        setState(() {
          _speechAvailable = ok;
          _activeLocaleId = localeId;
        });
      }
      return ok;
    } catch (_) {
      if (mounted) {
        setState(() {
          _speechAvailable = false;
        });
      }
      return false;
    }
  }

  String _buildConfirmationMessage({
    required String voiceLang,
    required HouseCustomer targetHouse,
    required DateTime startDate,
    required DateTime todayOnly,
    required DateTime tomorrowOnly,
    required int daysCount,
    required bool isNoMilk,
    required bool isAdditive,
    required bool markDelivered,
    required SlotType? targetSlot,
    required double? parsedLiters,
    required double finalSlotL,
  }) {
    final lStr = _fmtL(parsedLiters ?? 1.0);
    final totalStr = _fmtL(finalSlotL);
    final slotWordEn = targetSlot == SlotType.night
        ? 'night'
        : targetSlot == SlotType.evening
            ? 'evening'
            : 'morning';
    final slotWordTa = targetSlot == SlotType.night
        ? 'இரவு'
        : targetSlot == SlotType.evening
            ? 'மாலை'
            : 'காலை';
    final slotWordTe = targetSlot == SlotType.night
        ? 'రాత్రి'
        : targetSlot == SlotType.evening
            ? 'సాయంత్రం'
            : 'ఉదయం';

    if (voiceLang == 'ta_IN') {
      final dayTa = _dateKey(startDate) == _dateKey(tomorrowOnly)
          ? 'நாளை'
          : _dateKey(startDate) == _dateKey(todayOnly)
              ? 'இன்று'
              : _formatShortDate(startDate);
      final actionTa = isNoMilk
          ? 'பால் வேண்டாம் என குறிக்கப்பட்டுள்ளது'
          : markDelivered
              ? '$dayTa $slotWordTa $totalStr லிட்டர் வழங்கப்பட்டது என மாற்றப்பட்டுள்ளது'
              : isAdditive && parsedLiters != null
                  ? '$dayTa $slotWordTa $lStr லிட்டர் சேர்க்கப்பட்டு மொத்தம் $totalStr லிட்டராக உள்ளது'
                  : parsedLiters != null
                      ? '$dayTa $slotWordTa $totalStr லிட்டர் பால் அமைக்கப்பட்டுள்ளது'
                      : '$dayTa பால் திட்டம் புதுப்பிக்கப்பட்டுள்ளது';
      return 'கதவு எண் ${targetHouse.doorNo}, ${targetHouse.name}. $daysCount நாட்களுக்கு $actionTa. உறுதி செய்கிறீர்களா?';
    }

    if (voiceLang == 'te_IN') {
      final dayTe = _dateKey(startDate) == _dateKey(tomorrowOnly)
          ? 'రేపు'
          : _dateKey(startDate) == _dateKey(todayOnly)
              ? 'ఈరోజు'
              : _formatShortDate(startDate);
      final actionTe = isNoMilk
          ? 'పాలు వద్దు అని నమోదు చేయబడింది'
          : markDelivered
              ? '$dayTe $slotWordTe $totalStr లీటర్లు డెలివరీ అయినట్లు మార్చబడింది'
              : isAdditive && parsedLiters != null
                  ? '$dayTe $slotWordTe $lStr లీటర్లు అదనంగా కలిపి మొత్తం $totalStr లీటర్లు ఉంది'
                  : parsedLiters != null
                      ? '$dayTe $slotWordTe $totalStr లీటర్లు సెట్ చేయబడింది'
                      : '$dayTe పాల షెడ్యూల్ నవీకరించబడింది';
      return 'డోర్ నం ${targetHouse.doorNo}, ${targetHouse.name}. $daysCount రోజులకు $actionTe. నిర్ధారిస్తున్నారా?';
    }

    final dayEn = _dateKey(startDate) == _dateKey(tomorrowOnly)
        ? 'tomorrow'
        : _dateKey(startDate) == _dateKey(todayOnly)
            ? 'today'
            : _formatShortDate(startDate);
    final actionEn = isNoMilk
        ? 'marked as No Milk'
        : markDelivered
            ? 'marked $slotWordEn ${totalStr}L as Delivered for $dayEn'
            : isAdditive && parsedLiters != null
                ? 'added ${lStr}L to $slotWordEn for $dayEn (total ${totalStr}L)'
                : parsedLiters != null
                    ? 'set $slotWordEn to ${totalStr}L for $dayEn'
                    : 'updated schedule for $dayEn';
    return 'Door ${targetHouse.doorNo}, ${targetHouse.name}. $actionEn for $daysCount ${daysCount == 1 ? 'day' : 'days'}. Confirm and save?';
  }

  _ParsedVoicePlan? _parseCommandToPlan(String raw,
      {HouseCustomer? overrideHouse}) {
    final original = raw.trim();
    if (original.isEmpty || _houses.isEmpty) return null;

    final lower = _normalizeSpokenNumbers(original);

    HouseCustomer target = overrideHouse ?? _houses.first;
    if (overrideHouse == null) {
      int bestScore = 0;
      for (final h in _houses) {
        int score = 0;
        final doorLow = h.doorNo.toLowerCase().trim();
        final codeNum = h.code.toLowerCase().replaceAll('#', '').trim();
        final nameLow = h.name.toLowerCase().trim();

        if (doorLow.isNotEmpty &&
            RegExp('(^|[^a-z0-9])${RegExp.escape(doorLow)}([^a-z0-9]|\$)')
                .hasMatch(lower)) {
          score += 10;
        }
        if (codeNum.isNotEmpty &&
            RegExp('(^|[^a-z0-9])${RegExp.escape(codeNum)}([^a-z0-9]|\$)')
                .hasMatch(lower)) {
          score += 8;
        }
        if (nameLow.isNotEmpty && lower.contains(nameLow)) {
          score += 6;
        }
        if (score > bestScore) {
          bestScore = score;
          target = h;
        }
      }
    }

    final todayOnly = _dateOnly(DateTime.now());
    final tomorrowOnly = todayOnly.add(const Duration(days: 1));
    DateTime startDate = _dateOnly(_selectedDate);
    if (lower.contains('day after')) {
      startDate = todayOnly.add(const Duration(days: 2));
    } else if (lower.contains('tomorrow')) {
      startDate = tomorrowOnly;
    } else if (lower.contains('today')) {
      startDate = todayOnly;
    }

    int daysCount = 1;
    final daysMatch = RegExp(r'(\d+)\s*days?').firstMatch(lower);
    if (daysMatch != null) {
      daysCount = (int.tryParse(daysMatch.group(1)!) ?? 1).clamp(1, 31);
    }

    double? parsedLiters;
    final literMatch = RegExp(
            r'(\d+(?:\.\d+)?)\s*(?:l|lit(?:re|er)s?|liter|litres|liters)\b')
        .firstMatch(lower);
    if (literMatch != null) {
      parsedLiters = double.tryParse(literMatch.group(1)!);
    } else {
      final anyNumMatch = RegExp(r'(?:^|\s)(\d+(?:\.\d+)?)(?=\s|$)')
          .firstMatch(
              lower.replaceAll(RegExp(r'\b\d+\s*days?\b'), ''));
      if (anyNumMatch != null) {
        final cand = double.tryParse(anyNumMatch.group(1)!);
        if (cand != null && cand > 0 && cand <= 25) {
          parsedLiters = cand;
        }
      }
    }

    final isAdditive = lower.contains('add') ||
        lower.contains('extra') ||
        lower.contains('more') ||
        lower.contains('+');

    final isNoMilk = lower.contains('no milk') ||
        lower.contains('cancel') ||
        lower.contains('stop');

    SlotType? explicitSlot;
    if (lower.contains('night')) {
      explicitSlot = SlotType.night;
    } else if (lower.contains('evening')) {
      explicitSlot = SlotType.evening;
    } else if (lower.contains('morning')) {
      explicitSlot = SlotType.morning;
    }

    // Voice entries update planned quantities only. Delivery completion
    // must be verified by the server using the customer's one-time token.
    final markDelivered = false;

    final effectiveSlot = explicitSlot ?? SlotType.morning;

    final plannedMap = <String, DayHouseRecord>{};
    double sampleFinalSlotL = target.defaultMorningL > 0
        ? target.defaultMorningL
        : (parsedLiters ?? 1.0);

    for (int i = 0; i < daysCount; i++) {
      final d = startDate.add(Duration(days: i));
      final k = _dateKey(d);
      final base = _effectiveRecordFor(target, d);

      DayHouseRecord nextRec;
      if (isNoMilk) {
        nextRec = DayHouseRecord(
          morning: SlotEntry(
              status: SlotStatus.noMilk, liters: 0, updatedBy: _ownerLoginId),
          evening: SlotEntry(
              status: SlotStatus.noMilk, liters: 0, updatedBy: _ownerLoginId),
          night: SlotEntry(
              status: SlotStatus.noMilk, liters: 0, updatedBy: _ownerLoginId),
        );
        sampleFinalSlotL = 0;
      } else {
        final existingSlotEntry = effectiveSlot == SlotType.night
            ? base.night
            : (effectiveSlot == SlotType.evening ? base.evening : base.morning);
        final defaultSlotL = effectiveSlot == SlotType.night
            ? (target.defaultNightL > 0 ? target.defaultNightL : 1.0)
            : (effectiveSlot == SlotType.evening
                ? (target.defaultEveningL > 0 ? target.defaultEveningL : 1.0)
                : (target.defaultMorningL > 0 ? target.defaultMorningL : 1.0));

        final double l;
        if (isAdditive) {
          final addVal = parsedLiters ?? 1.0;
          final baseVal =
              existingSlotEntry.liters > 0 ? existingSlotEntry.liters : 0.0;
          l = baseVal + addVal;
        } else if (parsedLiters != null) {
          l = parsedLiters;
        } else {
          l = existingSlotEntry.liters > 0
              ? existingSlotEntry.liters
              : defaultSlotL;
        }

        final nextStatus =
            markDelivered ? SlotStatus.delivered : SlotStatus.pending;
        final nextEntry = SlotEntry(
          status: nextStatus,
          liters: l,
          updatedBy: _ownerLoginId,
        );

        nextRec = base.copyWith(
          morning: effectiveSlot == SlotType.morning ? nextEntry : null,
          evening: effectiveSlot == SlotType.evening ? nextEntry : null,
          night: effectiveSlot == SlotType.night ? nextEntry : null,
        );
        sampleFinalSlotL = l;
      }
      plannedMap[k] = nextRec;
    }

    final endDate = startDate.add(Duration(days: daysCount - 1));
    final resumeDate = startDate.add(Duration(days: daysCount));
    final slotLabel = _slotLabel(effectiveSlot);

    final actionSummary = isNoMilk
        ? 'No Milk (Stop Delivery)'
        : markDelivered
            ? '$slotLabel ${_fmtL(sampleFinalSlotL)}L → Delivered'
            : isAdditive && parsedLiters != null
                ? '$slotLabel +${_fmtL(parsedLiters)}L (Total ${_fmtL(sampleFinalSlotL)}L)'
                : parsedLiters != null
                    ? '$slotLabel ${_fmtL(sampleFinalSlotL)}L'
                    : 'Update $slotLabel Schedule';

    final spokenConfirmation = _buildConfirmationMessage(
      voiceLang: _selectedVoiceLang,
      targetHouse: target,
      startDate: startDate,
      todayOnly: todayOnly,
      tomorrowOnly: tomorrowOnly,
      daysCount: daysCount,
      isNoMilk: isNoMilk,
      isAdditive: isAdditive,
      markDelivered: markDelivered,
      targetSlot: explicitSlot ?? (parsedLiters != null ? SlotType.morning : null),
      parsedLiters: parsedLiters,
      finalSlotL: sampleFinalSlotL,
    );

    return _ParsedVoicePlan(
      originalCommand: original,
      targetHouse: target,
      startDate: startDate,
      endDate: endDate,
      resumeDate: resumeDate,
      daysCount: daysCount,
      actionSummary: actionSummary,
      spokenConfirmation: spokenConfirmation,
      isNoMilk: isNoMilk,
      isAdditive: isAdditive,
      markDelivered: markDelivered,
      targetSlot: explicitSlot,
      parsedLiters: parsedLiters,
      plannedRecordsByDateKey: plannedMap,
    );
  }

  Future<void> _commitParsedVoicePlan(_ParsedVoicePlan plan) async {
    final undoSnapshot = <String, Map<String, dynamic>>{};
    final tomorrowOnly = _dateOnly(DateTime.now()).add(const Duration(days: 1));

    plan.plannedRecordsByDateKey.forEach((dateKey, nextRec) {
      final parsedDate = DateTime.tryParse(dateKey) ?? plan.startDate;
      final prev = _effectiveRecordFor(plan.targetHouse, parsedDate);
      undoSnapshot[dateKey] = {plan.targetHouse.id: prev.toJson()};
      _recordsByDate.putIfAbsent(dateKey, () => {});
      _recordsByDate[dateKey]![plan.targetHouse.id] = nextRec;
    });

    setState(() {
      _selectedDate = plan.startDate;
      _calendarMonth = DateTime(plan.startDate.year, plan.startDate.month);
      _navIndex = 0;
      if (_dateKey(plan.startDate) == _dateKey(tomorrowOnly) ||
          _dateKey(plan.endDate) == _dateKey(tomorrowOnly)) {
        _tomorrowVoiceMarks[_dateKey(tomorrowOnly)] =
            'Door ${plan.targetHouse.doorNo} (${plan.targetHouse.name}) · ${plan.actionSummary}';
      }
      _commandCtrl.clear();
    });

    await _recordActivity(
      category: plan.markDelivered ? 'delivery' : 'voice',
      badgeText: plan.markDelivered ? 'DELIVERED' : 'VOICE ENTRY',
      title: 'Voice ($_selectedVoiceLang): "${plan.originalCommand}"',
      subtitle:
          '${plan.targetHouse.code} · Door ${plan.targetHouse.doorNo} — ${plan.targetHouse.name} · ${plan.actionSummary} (${_formatShortDate(plan.startDate)})',
      houseId: plan.targetHouse.id,
      undoSnapshot: undoSnapshot,
    );

    await _speakConfirmationInSelectedLanguage(
      plan.spokenConfirmation,
      voiceLang: _selectedVoiceLang,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: _emerald,
        content: Text(
          'Saved (${_voiceLangLabels[_selectedVoiceLang]}): Door ${plan.targetHouse.doorNo} (${plan.targetHouse.name}) · ${plan.actionSummary}',
        ),
      ),
    );
  }

  Future<void> _openVoiceSheetAndConfirm() async {
    if (_houses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add a house first using "+ House".'),
        ),
      );
      return;
    }

    await _ensureMicReady(forceReinit: !_speechAvailable);
    if (!mounted) return;

    HouseCustomer? manualHouseOverride;
    _ParsedVoicePlan? previewPlan = _commandCtrl.text.trim().isNotEmpty
        ? _parseCommandToPlan(_commandCtrl.text)
        : null;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _milkCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            Future<void> startOrStopMic() async {
              if (_isListening) {
                await _speech.stop();
                final finalCmd = _commandCtrl.text.trim();
                final parsed = _parseCommandToPlan(
                  finalCmd,
                  overrideHouse: manualHouseOverride,
                );
                setSheetState(() {
                  _isListening = false;
                  previewPlan = parsed;
                });
                if (mounted) setState(() {});
                if (parsed != null) {
                  if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                  await _commitParsedVoicePlan(parsed);
                }
                return;
              }

              final ready = await _ensureMicReady(forceReinit: true);
              if (!ready) {
                if (sheetCtx.mounted) {
                  ScaffoldMessenger.of(sheetCtx).showSnackBar(
                    const SnackBar(
                      content: Text(
                          'Mic/speech locale unavailable. Type or tap a quick command below.'),
                    ),
                  );
                }
                return;
              }

              setSheetState(() {
                _isListening = true;
                _commandCtrl.clear();
                previewPlan = null;
              });
              if (mounted) setState(() {});

              await _speech.listen(
                localeId: _activeLocaleId ?? _selectedVoiceLang,
                listenFor: const Duration(seconds: 18),
                pauseFor: const Duration(seconds: 3),
                listenOptions: stt.SpeechListenOptions(
                  listenMode: stt.ListenMode.dictation,
                  partialResults: true,
                  cancelOnError: false,
                ),
                onResult: (res) async {
                  if (!sheetCtx.mounted) return;
                  final words = res.recognizedWords;
                  final parsed = _parseCommandToPlan(
                    words,
                    overrideHouse: manualHouseOverride,
                  );
                  setSheetState(() {
                    _commandCtrl.text = words;
                    previewPlan = parsed;
                    if (res.finalResult) {
                      _isListening = false;
                    }
                  });
                  if (mounted) setState(() {});

                  if (res.finalResult && parsed != null) {
                    if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                    await _commitParsedVoicePlan(parsed);
                  }
                },
              );
            }

            final bottomInset = MediaQuery.of(sheetCtx).viewInsets.bottom;

            return Padding(
              padding: EdgeInsets.fromLTRB(18, 12, 18, bottomInset + 20),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFCBD5E1),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Voice Entry & Confirm',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: _dairySlate,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () async {
                            if (_isListening) {
                              await _speech.stop();
                              _isListening = false;
                            }
                            if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                          },
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Select Voice Language',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedVoiceLang,
                      isDense: true,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: _warmBorder),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: _warmBorder),
                        ),
                      ),
                      items: _voiceLangLabels.entries
                          .map(
                            (entry) => DropdownMenuItem<String>(
                              value: entry.key,
                              child: Text(
                                entry.value,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: _dairySlate,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (newLang) async {
                        if (newLang == null) return;
                        final bestLocale = await _resolveBestLocale(newLang,
                            forTts: false);
                        setSheetState(() {
                          _selectedVoiceLang = newLang;
                          _activeLocaleId = bestLocale;
                          if (_commandCtrl.text.trim().isNotEmpty) {
                            previewPlan = _parseCommandToPlan(
                              _commandCtrl.text,
                              overrideHouse: manualHouseOverride,
                            );
                          }
                        });
                        if (mounted) setState(() {});
                        if (_isListening) {
                          await _speech.stop();
                          setSheetState(() => _isListening = false);
                        }
                        await _persistAll();
                      },
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _commandCtrl,
                            style: const TextStyle(
                                fontSize: 13, color: _dairySlate),
                            onChanged: (val) {
                              setSheetState(() {
                                previewPlan = _parseCommandToPlan(
                                  val,
                                  overrideHouse: manualHouseOverride,
                                );
                              });
                            },
                            decoration: InputDecoration(
                              isDense: true,
                              filled: true,
                              fillColor: Colors.white,
                              hintText: _selectedVoiceLang == 'ta_IN'
                                  ? 'உதா: இரவு 1 லிட்டர்'
                                  : _selectedVoiceLang == 'te_IN'
                                      ? 'ఉదా: రాత్రి 1 లీటర్'
                                      : 'e.g. night 1 liter',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide:
                                    const BorderSide(color: _warmBorder),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: startOrStopMic,
                          style: FilledButton.styleFrom(
                            backgroundColor: _isListening
                                ? Colors.red.shade600
                                : _emerald,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Icon(
                            _isListening ? Icons.stop : Icons.mic,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: (_selectedVoiceLang == 'ta_IN'
                                ? [
                                    'காலை 1 லிட்டர்',
                                    'மாலை 1 லிட்டர்',
                                    'இரவு 1 லிட்டர்',
                                  ]
                                : _selectedVoiceLang == 'te_IN'
                                    ? [
                                        'ఉదయం 1 లీటర్',
                                        'సాయంత్రం 1 లీటర్',
                                        'రాత్రి 1 లీటర్',
                                      ]
                                    : [
                                        'morning 1 liter',
                                        'evening 1 liter',
                                        'night 1 liter',
                                      ])
                            .map((sample) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ActionChip(
                              backgroundColor: Colors.white,
                              side: const BorderSide(color: _warmBorder),
                              label: Text(sample,
                                  style: const TextStyle(fontSize: 11)),
                              onPressed: () {
                                setSheetState(() {
                                  _commandCtrl.text = sample;
                                  previewPlan = _parseCommandToPlan(
                                    sample,
                                    overrideHouse: manualHouseOverride,
                                  );
                                });
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    if (previewPlan != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _emerald, width: 1.4),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.verified_outlined,
                                    color: _emerald, size: 18),
                                const SizedBox(width: 6),
                                const Expanded(
                                  child: Text(
                                    'CONFIRM ENTRY DETAILS',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: _emerald,
                                    ),
                                  ),
                                ),
                                DropdownButton<String>(
                                  value: previewPlan!.targetHouse.id,
                                  isDense: true,
                                  underline: const SizedBox.shrink(),
                                  items: _houses
                                      .map((h) => DropdownMenuItem(
                                            value: h.id,
                                            child: Text(
                                              'Door ${h.doorNo} (${h.name})',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ))
                                      .toList(),
                                  onChanged: (newId) {
                                    if (newId == null) return;
                                    final found = _findHouseById(newId);
                                    if (found != null) {
                                      setSheetState(() {
                                        manualHouseOverride = found;
                                        previewPlan = _parseCommandToPlan(
                                          _commandCtrl.text,
                                          overrideHouse: found,
                                        );
                                      });
                                    }
                                  },
                                ),
                              ],
                            ),
                            const Divider(height: 16),
                            _confirmDetailRow(
                              'Action',
                              previewPlan!.actionSummary,
                            ),
                            const SizedBox(height: 4),
                            _confirmDetailRow(
                              'Date Range',
                              previewPlan!.daysCount > 1
                                  ? '${_formatShortDate(previewPlan!.startDate)} – ${_formatShortDate(previewPlan!.endDate)} (${previewPlan!.daysCount} Days)'
                                  : _formatFullDate(previewPlan!.startDate),
                            ),
                            const SizedBox(height: 4),
                            _confirmDetailRow(
                              'Resumes Normal',
                              _formatShortDate(previewPlan!.resumeDate),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  IconButton(
                                    onPressed: () =>
                                        _speakConfirmationInSelectedLanguage(
                                      previewPlan!.spokenConfirmation,
                                      voiceLang: _selectedVoiceLang,
                                    ),
                                    icon: const Icon(Icons.volume_up,
                                        color: _emerald, size: 20),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      previewPlan!.spokenConfirmation,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: _dairySlate,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () {
                                      setSheetState(() {
                                        _commandCtrl.clear();
                                        previewPlan = null;
                                      });
                                    },
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: _dairySlate,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 12),
                                    ),
                                    child: const Text('Clear'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 2,
                                  child: FilledButton.icon(
                                    onPressed: () async {
                                      final toSave = previewPlan!;
                                      if (sheetCtx.mounted) {
                                        Navigator.pop(sheetCtx);
                                      }
                                      await _commitParsedVoicePlan(toSave);
                                    },
                                    style: FilledButton.styleFrom(
                                      backgroundColor: _emerald,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 12),
                                    ),
                                    icon: const Icon(Icons.check_circle,
                                        size: 18),
                                    label: const Text(
                                      'Confirm & Save',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _confirmDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 105,
          child: Text(
            '$label:',
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF475569),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              color: _dairySlate,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _undoLogEntry(ActivityLogEntry entry) async {
    final snap = entry.undoSnapshot;
    if (snap == null || snap.isEmpty) return;

    setState(() {
      snap.forEach((dateStr, inner) {
        _recordsByDate.putIfAbsent(dateStr, () => {});
        inner.forEach((houseId, recJson) {
          _recordsByDate[dateStr]![houseId] =
              DayHouseRecord.fromJson(Map<String, dynamic>.from(recJson));
        });
      });
    });

    await _recordActivity(
      category: 'status',
      badgeText: 'UNDO APPLIED',
      title: 'Reverted: ${entry.title}',
      subtitle: 'Restored previous schedule values',
      houseId: entry.houseId,
    );
  }

  Future<void> _openCalendarDateModal(DateTime clickedDate) async {
    final defaultFrom = _dateOnly(clickedDate);
    final defaultTo = _dateOnly(clickedDate).add(const Duration(days: 4));
    final dayNotices = _dayNoticesForDate(clickedDate);

    String searchQuery = '';
    String filterTab = 'all';

    final Map<String, PlanPreset> presetByHouse = {
      for (final h in _houses)
        h.id: h.activePlan?.preset ?? PlanPreset.defaultPlan,
    };
    final Map<String, DateTime> fromByHouse = {
      for (final h in _houses)
        h.id: h.activePlan != null
            ? _dateOnly(h.activePlan!.fromDate)
            : defaultFrom,
    };
    final Map<String, DateTime> toByHouse = {
      for (final h in _houses)
        h.id: h.activePlan != null ? _dateOnly(h.activePlan!.toDate) : defaultTo,
    };

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final filteredHouses = _houses.where((h) {
              final q = searchQuery.trim().toLowerCase();
              final matchesSearch = q.isEmpty ||
                  h.name.toLowerCase().contains(q) ||
                  h.doorNo.toLowerCase().contains(q) ||
                  h.code.toLowerCase().contains(q) ||
                  h.phone.toLowerCase().contains(q) ||
                  h.routeAddress.toLowerCase().contains(q) ||
                  h.googleMapUrl.toLowerCase().contains(q);
              if (!matchesSearch) return false;

              final p = presetByHouse[h.id] ?? PlanPreset.defaultPlan;
              if (filterTab == 'noMilk') {
                return p == PlanPreset.noMilk;
              }
              if (filterTab == 'modified') {
                return p != PlanPreset.defaultPlan;
              }
              return true;
            }).toList();

            final noMilkCount = _houses
                .where((h) => presetByHouse[h.id] == PlanPreset.noMilk)
                .length;

            final modifiedCount = _houses
                .where((h) =>
                    (presetByHouse[h.id] ?? PlanPreset.defaultPlan) !=
                    PlanPreset.defaultPlan)
                .length;

            return Dialog(
              backgroundColor: _milkCard,
              insetPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: 560, maxHeight: 740),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 16, 12, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _formatFullDate(clickedDate),
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    color: _dairySlate,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Tomorrow & Future Plan Entry',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(ctx),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                    ),
                    if (dayNotices.isNotEmpty)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.fromLTRB(18, 0, 18, 10),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFF59E0B)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Schedule Notices (Leave / Missed / Extra / Voice)',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF92400E),
                              ),
                            ),
                            const SizedBox(height: 4),
                            ...dayNotices.map(
                              (n) => Text(
                                '• $n',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF78350F),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: _houses.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text(
                                      'No houses added yet.',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: _dairySlate,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    FilledButton.icon(
                                      style: FilledButton.styleFrom(
                                          backgroundColor: _emerald),
                                      onPressed: () {
                                        Navigator.pop(ctx);
                                        _openAddOrEditHouseDialog();
                                      },
                                      icon: const Icon(Icons.add, size: 16),
                                      label: const Text('Add First House'),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : ListView(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 18),
                              children: [
                                TextField(
                                  onChanged: (v) =>
                                      setModalState(() => searchQuery = v),
                                  decoration: InputDecoration(
                                    isDense: true,
                                    filled: true,
                                    fillColor: Colors.white,
                                    hintText:
                                        'Search person by name, door, code, route...',
                                    prefixIcon:
                                        const Icon(Icons.search, size: 18),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide:
                                          const BorderSide(color: _warmBorder),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: [
                                      _modalFilterPill(
                                        'All (${_houses.length})',
                                        filterTab == 'all',
                                        () => setModalState(
                                            () => filterTab = 'all'),
                                      ),
                                      _modalFilterPill(
                                        'Tomorrow Plans',
                                        filterTab == 'tomorrow',
                                        () {
                                          final tmrw = _dateOnly(DateTime.now())
                                              .add(const Duration(days: 1));
                                          setModalState(() {
                                            filterTab = 'tomorrow';
                                            for (final h in _houses) {
                                              fromByHouse[h.id] = tmrw;
                                              if ((toByHouse[h.id] ?? tmrw)
                                                  .isBefore(tmrw)) {
                                                toByHouse[h.id] = tmrw;
                                              }
                                            }
                                          });
                                        },
                                      ),
                                      _modalFilterPill(
                                        'No Milk ($noMilkCount)',
                                        filterTab == 'noMilk',
                                        () => setModalState(
                                            () => filterTab = 'noMilk'),
                                      ),
                                      _modalFilterPill(
                                        'Modified Qty ($modifiedCount)',
                                        filterTab == 'modified',
                                        () => setModalState(
                                            () => filterTab = 'modified'),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                ...filteredHouses.map((h) {
                                  final currentPreset = presetByHouse[h.id] ??
                                      PlanPreset.defaultPlan;
                                  final hFrom =
                                      fromByHouse[h.id] ?? defaultFrom;
                                  final rawTo = toByHouse[h.id] ?? defaultTo;
                                  final hTo =
                                      rawTo.isBefore(hFrom) ? hFrom : rawTo;
                                  final hDays = hTo.difference(hFrom).inDays + 1;
                                  final previewRec =
                                      _buildRecordForPreset(h, currentPreset);
                                  final dotCol = _dotColorForHouse(h);

                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: _warmBorder),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              width: 10,
                                              height: 10,
                                              decoration: BoxDecoration(
                                                color: dotCol,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                '${h.code} · Door ${h.doorNo} — ${h.name}',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 14,
                                                  color: _dairySlate,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              '₹${h.ratePerLiter.toStringAsFixed(0)}/L',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12,
                                                color: Color(0xFF0284C7),
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (h.routeAddress
                                            .trim()
                                            .isNotEmpty) ...[
                                          const SizedBox(height: 3),
                                          Text(
                                            'Route: ${h.routeAddress}',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: Color(0xFF475569),
                                            ),
                                          ),
                                        ],
                                        const SizedBox(height: 4),
                                        Text(
                                          'Morn: ${_slotPreviewText(previewRec.morning)} · Eve: ${_slotPreviewText(previewRec.evening)} · Night: ${_slotPreviewText(previewRec.night)}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: Color(0xFF64748B),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: OutlinedButton.icon(
                                                onPressed: () async {
                                                  final picked =
                                                      await showDatePicker(
                                                    context: ctx,
                                                    initialDate: hFrom,
                                                    firstDate: DateTime(2024),
                                                    lastDate: DateTime(2030),
                                                  );
                                                  if (picked != null) {
                                                    setModalState(() {
                                                      final dFrom =
                                                          _dateOnly(picked);
                                                      fromByHouse[h.id] = dFrom;
                                                      if (hTo.isBefore(dFrom)) {
                                                        toByHouse[h.id] = dFrom;
                                                      }
                                                    });
                                                  }
                                                },
                                                icon: const Icon(
                                                    Icons.calendar_today,
                                                    size: 13),
                                                label: Text(
                                                  'From: ${_formatShortDate(hFrom)}',
                                                  style: const TextStyle(
                                                      fontSize: 11),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: OutlinedButton.icon(
                                                onPressed: () async {
                                                  final picked =
                                                      await showDatePicker(
                                                    context: ctx,
                                                    initialDate: hTo,
                                                    firstDate: hFrom,
                                                    lastDate: DateTime(2030),
                                                  );
                                                  if (picked != null) {
                                                    setModalState(() {
                                                      toByHouse[h.id] =
                                                          _dateOnly(picked);
                                                    });
                                                  }
                                                },
                                                icon: const Icon(
                                                    Icons.calendar_today,
                                                    size: 13),
                                                label: Text(
                                                  'To: ${_formatShortDate(hTo)}',
                                                  style: const TextStyle(
                                                      fontSize: 11),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 6),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFFEF3C7),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                '$hDays d',
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                  color: Color(0xFF92400E),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'Plan (${_formatShortDate(hFrom)} – ${_formatShortDate(hTo)}): ${_presetLabel(currentPreset)}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: _emerald,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 6,
                                          children: PlanPreset.values
                                              .where((p) =>
                                                  p != PlanPreset.defaultPlan)
                                              .followedBy(
                                                  [PlanPreset.defaultPlan]).map(
                                                  (presetOption) {
                                            final isActive =
                                                currentPreset == presetOption;
                                            return InkWell(
                                              onTap: () {
                                                setModalState(() {
                                                  presetByHouse[h.id] =
                                                      presetOption;
                                                });
                                              },
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 9,
                                                        vertical: 5),
                                                decoration: BoxDecoration(
                                                  color: isActive
                                                      ? const Color(0xFFD1FAE5)
                                                      : const Color(0xFFF8FAFC),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  border: Border.all(
                                                    color: isActive
                                                        ? _emerald
                                                        : const Color(
                                                            0xFFCBD5E1),
                                                  ),
                                                ),
                                                child: Text(
                                                  _presetLabel(presetOption),
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                    color: isActive
                                                        ? _emerald
                                                        : _dairySlate,
                                                  ),
                                                ),
                                              ),
                                            );
                                          }).toList(),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                              ],
                            ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                      decoration: const BoxDecoration(
                        border: Border(top: BorderSide(color: _warmBorder)),
                      ),
                      child: Row(
                        children: [
                          FilledButton.icon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              setState(() {
                                _selectedDate = defaultFrom;
                                _navIndex = 0;
                              });
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF059669),
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(Icons.grid_on, size: 15),
                            label: const Text('Timetable',
                                style: TextStyle(fontSize: 12)),
                          ),
                          const Spacer(),
                          if (_houses.isNotEmpty)
                            FilledButton(
                              onPressed: () async {
                                for (final h in _houses) {
                                  final chosen = presetByHouse[h.id] ??
                                      PlanPreset.defaultPlan;
                                  final cFrom =
                                      fromByHouse[h.id] ?? defaultFrom;
                                  final cTo = toByHouse[h.id] ?? defaultTo;
                                  await _applyPersonCustomPlan(
                                    house: h,
                                    preset: chosen,
                                    fromDate: cFrom,
                                    toDate: cTo,
                                  );
                                }
                                if (ctx.mounted) Navigator.pop(ctx);
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: _emerald,
                                foregroundColor: Colors.white,
                              ),
                              child: const Text('Save Plan',
                                  style: TextStyle(fontSize: 12)),
                            ),
                          const SizedBox(width: 6),
                          OutlinedButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Close',
                                style: TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _modalFilterPill(String label, bool active, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: active ? _dairySlate : Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: active ? _dairySlate : _warmBorder),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: active ? Colors.white : _dairySlate,
            ),
          ),
        ),
      ),
    );
  }

  String _slotPreviewText(SlotEntry e) {
    if (e.status == SlotStatus.none) return '—';
    if (e.status == SlotStatus.noMilk) return 'No Milk';
    return '${_fmtL(e.liters)}L';
  }

  Future<void> _openAddOrEditHouseDialog({HouseCustomer? existing}) async {
    final isEdit = existing != null;
    final codeCtrl = TextEditingController(
        text: existing?.code ?? '#${101 + _houses.length}');
    final doorCtrl = TextEditingController(text: existing?.doorNo ?? '');
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final routeAddrCtrl =
        TextEditingController(text: existing?.routeAddress ?? '');
    final initialMapValue = (existing?.googleMapUrl.trim().isNotEmpty ?? false)
        ? existing!.googleMapUrl.trim()
        : '';
    final houseMapCtrl = TextEditingController(text: initialMapValue);
    final rateCtrl = TextEditingController(
        text: existing?.ratePerLiter.toStringAsFixed(0) ?? '44');
    final mornCtrl = TextEditingController(
        text: existing != null ? _fmtL(existing.defaultMorningL) : '1.0');
    final eveCtrl = TextEditingController(
        text: existing != null ? _fmtL(existing.defaultEveningL) : '0');
    final nightCtrl = TextEditingController(
        text: existing != null ? _fmtL(existing.defaultNightL) : '0');

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final hasSavedHouseMap = !_isGenericMapsHome(houseMapCtrl.text);
          final activeMapUrl = _resolveIndividualLocationUrl(
            savedMapLink: houseMapCtrl.text,
            routeAddress: routeAddrCtrl.text,
            doorNo: doorCtrl.text,
            customerName: nameCtrl.text,
          );

          return AlertDialog(
            backgroundColor: _milkCard,
            title: Text(isEdit ? 'Edit Customer House' : 'Add Customer House'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: codeCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Code (#101)'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: doorCtrl,
                          onChanged: (_) => setDialogState(() {}),
                          decoration:
                              const InputDecoration(labelText: 'Door No'),
                        ),
                      ),
                    ],
                  ),
                  TextField(
                    controller: nameCtrl,
                    onChanged: (_) => setDialogState(() {}),
                    decoration:
                        const InputDecoration(labelText: 'Customer Name'),
                  ),
                  TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration:
                        const InputDecoration(labelText: 'Phone Number'),
                  ),
                  TextField(
                    controller: routeAddrCtrl,
                    onChanged: (_) => setDialogState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Route Address',
                      hintText: 'Street / Area / Landmark',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F9FF),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFBAE6FD)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Google Location (Individual House)',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: _dairySlate,
                              ),
                            ),
                            Text(
                              hasSavedHouseMap
                                  ? 'Saved for this house'
                                  : 'Uses house address',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: hasSavedHouseMap
                                    ? _emerald
                                    : const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        InkWell(
                          onTap: () => _launchMapsUrl(activeMapUrl),
                          child: Row(
                            children: [
                              const Icon(Icons.location_on,
                                  size: 17, color: Color(0xFF0284C7)),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Google Location · $activeMapUrl',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF0284C7),
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: houseMapCtrl,
                          onChanged: (_) => setDialogState(() {}),
                          decoration: const InputDecoration(
                            isDense: true,
                            labelText: 'Saved House Google Map Link / Pin',
                            hintText: 'Paste house Google Maps link or location',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  TextField(
                    controller: rateCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Rate (₹/L)'),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: mornCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Morn (L)'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: eveCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Eve (L)'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: nightCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Night (L)'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: _emerald),
                onPressed: () async {
                  final door = doorCtrl.text.trim();
                  final name = nameCtrl.text.trim();
                  if (door.isEmpty || name.isEmpty) return;

                  final cleanedMapInput = _isGenericMapsHome(houseMapCtrl.text)
                      ? ''
                      : houseMapCtrl.text.trim();

                  if (isEdit) {
                    final updated = existing.copyWith(
                      code: codeCtrl.text.trim().isEmpty
                          ? existing.code
                          : codeCtrl.text.trim(),
                      doorNo: door,
                      name: name,
                      phone: phoneCtrl.text.trim(),
                      routeAddress: routeAddrCtrl.text.trim(),
                      googleMapUrl: cleanedMapInput,
                      ratePerLiter: double.tryParse(rateCtrl.text.trim()) ??
                          existing.ratePerLiter,
                      defaultMorningL: double.tryParse(mornCtrl.text.trim()) ??
                          existing.defaultMorningL,
                      defaultEveningL: double.tryParse(eveCtrl.text.trim()) ??
                          existing.defaultEveningL,
                      defaultNightL: double.tryParse(nightCtrl.text.trim()) ??
                          existing.defaultNightL,
                    );
                    setState(() {
                      final idx =
                          _houses.indexWhere((h) => h.id == existing.id);
                      if (idx != -1) _houses[idx] = updated;
                    });
                    await _recordActivity(
                      category: 'owner',
                      badgeText: 'HOUSE UPDATED',
                      title:
                          'Updated ${updated.code} ${updated.doorNo} — ${updated.name}',
                      subtitle:
                          'Rate ₹${updated.ratePerLiter.toStringAsFixed(0)}/L · ${updated.routeAddress}${updated.googleMapUrl.isNotEmpty ? ' · ${updated.googleMapUrl}' : ''}',
                      houseId: updated.id,
                    );
                  } else {
                    final house = HouseCustomer(
                      id: 'h_${DateTime.now().millisecondsSinceEpoch}',
                      code: codeCtrl.text.trim().isEmpty
                          ? '#${101 + _houses.length}'
                          : codeCtrl.text.trim(),
                      doorNo: door,
                      name: name,
                      phone: phoneCtrl.text.trim(),
                      routeAddress: routeAddrCtrl.text.trim(),
                      googleMapUrl: cleanedMapInput,
                      ratePerLiter:
                          double.tryParse(rateCtrl.text.trim()) ?? 44.0,
                      defaultMorningL:
                          double.tryParse(mornCtrl.text.trim()) ?? 1.0,
                      defaultEveningL:
                          double.tryParse(eveCtrl.text.trim()) ?? 0.0,
                      defaultNightL:
                          double.tryParse(nightCtrl.text.trim()) ?? 0.0,
                    );
                    setState(() => _houses.add(house));
                    await _recordActivity(
                      category: 'owner',
                      badgeText: 'HOUSE ADDED',
                      title:
                          'Added ${house.code} ${house.doorNo} — ${house.name}',
                      subtitle:
                          'Rate ₹${house.ratePerLiter.toStringAsFixed(0)}/L · ${house.routeAddress}${house.googleMapUrl.isNotEmpty ? ' · ${house.googleMapUrl}' : ''}',
                      houseId: house.id,
                    );
                  }

                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: Text(isEdit ? 'Update House' : 'Save House'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openPersonProfileDialog(HouseCustomer house) async {
    DateTime planFrom = house.activePlan != null
        ? _dateOnly(house.activePlan!.fromDate)
        : _dateOnly(_selectedDate).add(const Duration(days: 1));
    DateTime planTo = house.activePlan != null
        ? _dateOnly(house.activePlan!.toDate)
        : planFrom.add(const Duration(days: 1));
    PlanPreset chosenPreset = house.activePlan?.preset ?? PlanPreset.extraHalfL;
    final resolvedMapLink = _googleMapsUrlForHouse(house);

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setProfileState) {
          final safeEnd = planTo.isBefore(planFrom) ? planFrom : planTo;
          final daySpan = safeEnd.difference(planFrom).inDays + 1;
          final houseLogs =
              _activityLogs.where((l) => l.houseId == house.id).take(8).toList();

          return AlertDialog(
            backgroundColor: _milkCard,
            title: Text('${house.code} · Door ${house.doorNo} — ${house.name}'),
            content: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rate: ₹${house.ratePerLiter.toStringAsFixed(0)}/L · Phone: ${house.phone.isEmpty ? "—" : house.phone}',
                      style: const TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Route Address: ${house.routeAddress.isEmpty ? "Not set" : house.routeAddress}',
                      style: const TextStyle(
                          fontSize: 12, color: Color(0xFF334155)),
                    ),
                    const SizedBox(height: 6),
                    OutlinedButton.icon(
                      onPressed: () => _launchMapsUrl(resolvedMapLink),
                      icon: const Icon(Icons.location_on,
                          size: 15, color: _emerald),
                      label: Text(
                        'Google Location · $resolvedMapLink',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: _emerald),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Default: Morn ${_fmtL(house.defaultMorningL)}L · Eve ${_fmtL(house.defaultEveningL)}L · Night ${_fmtL(house.defaultNightL)}L',
                      style: const TextStyle(
                          fontSize: 12, color: Color(0xFF475569)),
                    ),
                    const Divider(height: 18),
                    const Text(
                      'Upcoming Custom Milk Schedule Plan',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: _dairySlate,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final p = await showDatePicker(
                                context: ctx,
                                initialDate: planFrom,
                                firstDate: DateTime(2024),
                                lastDate: DateTime(2030),
                              );
                              if (p != null) {
                                setProfileState(() {
                                  planFrom = _dateOnly(p);
                                  if (planTo.isBefore(planFrom)) {
                                    planTo = planFrom;
                                  }
                                });
                              }
                            },
                            icon: const Icon(Icons.event, size: 14),
                            label: Text(
                              'From: ${_formatShortDate(planFrom)}',
                              style: const TextStyle(fontSize: 11),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final p = await showDatePicker(
                                context: ctx,
                                initialDate: safeEnd,
                                firstDate: planFrom,
                                lastDate: DateTime(2030),
                              );
                              if (p != null) {
                                setProfileState(() => planTo = _dateOnly(p));
                              }
                            },
                            icon: const Icon(Icons.event_available, size: 14),
                            label: Text(
                              'To: ${_formatShortDate(safeEnd)} ($daySpan d)',
                              style: const TextStyle(fontSize: 11),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: PlanPreset.values.map((preset) {
                        final active = chosenPreset == preset;
                        return InkWell(
                          onTap: () {
                            setProfileState(() => chosenPreset = preset);
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 5),
                            decoration: BoxDecoration(
                              color: active
                                  ? const Color(0xFFD1FAE5)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: active ? _emerald : _warmBorder,
                              ),
                            ),
                            child: Text(
                              _presetLabel(preset),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: active ? _emerald : _dairySlate,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style:
                            FilledButton.styleFrom(backgroundColor: _emerald),
                        onPressed: () async {
                          await _applyPersonCustomPlan(
                            house: house,
                            preset: chosenPreset,
                            fromDate: planFrom,
                            toDate: safeEnd,
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        icon: const Icon(Icons.check, size: 16),
                        label: Text(
                          'Apply ${_presetLabel(chosenPreset)} (${_formatShortDate(planFrom)} – ${_formatShortDate(safeEnd)})',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                    const Divider(height: 18),
                    const Text(
                      'Recent Customer Activity',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    if (houseLogs.isEmpty)
                      const Text(
                        'No recent logs for this house yet.',
                        style:
                            TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      )
                    else
                      ...houseLogs.map(
                        (l) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '• [${l.badgeText}] ${l.title} (${_formatShortDate(l.timestamp)})',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  _openAddOrEditHouseDialog(existing: house);
                },
                child: const Text('Edit House'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: _dairySlate),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_ownerSignedIn) {
      return Scaffold(
        backgroundColor: _creamBg,
        body: _CowThemeBackground(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: _buildOpeningLoginScreen(),
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _creamBg,
      body: Column(
        children: [
          _buildTopDairyHeader(),
          Expanded(
            child: _CowThemeBackground(child: _buildActiveTabBody()),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openVoiceSheetAndConfirm,
        backgroundColor: _isListening ? Colors.red.shade600 : _emerald,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        icon: Icon(_isListening ? Icons.graphic_eq : Icons.mic),
        label: const Text(
          'Voice Entry',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _navIndex,
        onDestinationSelected: (i) => setState(() => _navIndex = i),
        backgroundColor: _milkCard,
        indicatorColor: const Color(0xFFD1FAE5),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.grid_on_outlined),
            selectedIcon: Icon(Icons.grid_on, color: _emerald),
            label: 'Timetable',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_today_outlined),
            selectedIcon: Icon(Icons.calendar_today, color: _emerald),
            label: 'Calendar',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_outlined),
            selectedIcon: Icon(Icons.receipt, color: _emerald),
            label: 'Log',
          ),
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: _emerald),
            label: 'Houses',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long, color: _emerald),
            label: 'Billing',
          ),
        ],
      ),
    );
  }

  Widget _buildTopDairyHeader() {
    return Container(
      decoration: const BoxDecoration(
        color: _headerWarmCream,
        border: Border(bottom: BorderSide(color: _warmBorder, width: 1.2)),
      ),
      padding: EdgeInsets.fromLTRB(
        14,
        MediaQuery.of(context).padding.top + 8,
        14,
        10,
      ),
      child: Row(
        children: [
          const _CowMilkBadge(size: 40),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'MilkRoute Voice',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _dairySlate,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'Morning · Evening · Night',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Color(0xFF64748B), fontSize: 11),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: _openOwnerAccountDialog,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFEFE8D8),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _warmBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.verified_user_outlined,
                      color: _emerald, size: 14),
                  const SizedBox(width: 4),
                  Text(
                    _ownerLoginId,
                    style: const TextStyle(
                      color: _dairySlate,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          FilledButton.icon(
            onPressed: () => _openAddOrEditHouseDialog(),
            style: FilledButton.styleFrom(
              backgroundColor: _emerald,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.add, size: 16),
            label: const Text(
              'House',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOpeningLoginScreen() {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
        decoration: BoxDecoration(
          color: _milkCard,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFEAE2CF)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x141E293B),
              blurRadius: 24,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(child: _CowMilkBadge(size: 70)),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFF3ECE0),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() {
                        _isNewUserLogMode = false;
                        _authError = null;
                      }),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: !_isNewUserLogMode
                              ? Colors.white
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.check_circle,
                              size: 15,
                              color: !_isNewUserLogMode
                                  ? _emerald
                                  : const Color(0xFF64748B),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Owner Sign In',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: !_isNewUserLogMode
                                    ? _dairySlate
                                    : const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() {
                        _isNewUserLogMode = true;
                        _authError = null;
                      }),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: _isNewUserLogMode
                              ? Colors.white
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.person_outline,
                              size: 15,
                              color: _isNewUserLogMode
                                  ? _emerald
                                  : const Color(0xFF64748B),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'New User Login',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: _isNewUserLogMode
                                    ? _dairySlate
                                    : const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Column(
                children: [
                  Text(
                    _isNewUserLogMode ? 'New User Log' : 'Owner Login',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _isNewUserLogMode
                        ? 'Create New User ID & Password for MilkRoute Voice'
                        : 'Authorized Access to MilkRoute Voice',
                    style:
                        const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (!_isNewUserLogMode) ...[
              const Text(
                'User ID / Owner ID',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _dairySlate),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _loginUserIdCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: Colors.white,
                  hintText: 'GAUT_01',
                  prefixIcon: const Icon(Icons.assignment_ind_outlined,
                      size: 18, color: Color(0xFF64748B)),
                  suffixIcon:
                      const Icon(Icons.check_circle, color: _emerald, size: 18),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE2D9C5)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Password',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _dairySlate),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _loginPasswordCtrl,
                obscureText: _obscurePassword,
                onSubmitted: (_) => _handleOwnerSignIn(),
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: Colors.white,
                  hintText: 'Default: milk123',
                  prefixIcon: const Icon(Icons.vpn_key_outlined,
                      size: 18, color: Color(0xFF64748B)),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 18,
                      color: const Color(0xFF64748B),
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE2D9C5)),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: Checkbox(
                      value: _rememberOwnerId,
                      activeColor: _emerald,
                      onChanged: (v) =>
                          setState(() => _rememberOwnerId = v ?? true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text('Remember ID', style: TextStyle(fontSize: 12)),
                  const Spacer(),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _authError =
                            'Default owner password for GAUT_01 is milk123';
                      });
                    },
                    child: const Text(
                      'Forgot Password?',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _emerald,
                      ),
                    ),
                  ),
                ],
              ),
            ] else ...[
              const Text(
                'New User ID',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _dairySlate),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _newUserIdCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: Colors.white,
                  hintText: 'e.g. STAFF_02',
                  prefixIcon:
                      const Icon(Icons.assignment_ind_outlined, size: 18),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE2D9C5)),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Create Password',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _dairySlate),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _newUserPassCtrl,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: Colors.white,
                  hintText: 'Enter new password',
                  prefixIcon: const Icon(Icons.vpn_key_outlined, size: 18),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE2D9C5)),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Confirm Password',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _dairySlate),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _confirmNewUserPassCtrl,
                obscureText: _obscurePassword,
                onSubmitted: (_) => _handleRegisterNewUserLog(),
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: Colors.white,
                  hintText: 'Re-enter password',
                  prefixIcon: const Icon(Icons.lock_outline, size: 18),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE2D9C5)),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: Checkbox(
                      value: _agreeNewUserPolicy,
                      activeColor: _emerald,
                      onChanged: (v) =>
                          setState(() => _agreeNewUserPolicy = v ?? true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'I agree to Terms of Use & Access Policy',
                      style: TextStyle(fontSize: 12, color: _dairySlate),
                    ),
                  ),
                ],
              ),
            ],
            if (_authError != null) ...[
              const SizedBox(height: 8),
              Text(
                _authError!,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFFDC2626),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _isNewUserLogMode
                    ? _handleRegisterNewUserLog
                    : _handleOwnerSignIn,
                style: FilledButton.styleFrom(
                  backgroundColor: _emerald,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.vpn_key, size: 17),
                label: Text(
                  _isNewUserLogMode
                      ? 'Create New User Log & Sign In'
                      : 'Sign In to Activity Log',
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: TextButton(
                onPressed: () => setState(() {
                  _isNewUserLogMode = !_isNewUserLogMode;
                  _authError = null;
                }),
                child: Text(
                  _isNewUserLogMode
                      ? '← Already have an ID? Back to Owner Sign In'
                      : '+ Create New User ID / Register New User Log',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _emerald,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveTabBody() {
    switch (_navIndex) {
      case 0:
        return _buildTimetableView();
      case 1:
        return _buildCalendarView();
      case 2:
        return _buildActivityLogView();
      case 3:
        return _buildHousesView();
      case 4:
      default:
        return _buildBillingView();
    }
  }

  Widget _buildTimetableView() {
    int mornCount = 0;
    int eveCount = 0;
    int nightCount = 0;
    int noMilkCount = 0;
    int missedCount = 0;
    double forecastL = 0.0;
    double deliveredValue = 0.0;

    for (final h in _houses) {
      final rec = _effectiveRecordFor(h, _selectedDate);
      if (rec.morning.status == SlotStatus.delivered) {
        mornCount++;
        deliveredValue += rec.morning.liters * h.ratePerLiter;
      }
      if (rec.evening.status == SlotStatus.delivered) {
        eveCount++;
        deliveredValue += rec.evening.liters * h.ratePerLiter;
      }
      if (rec.night.status == SlotStatus.delivered) {
        nightCount++;
        deliveredValue += rec.night.liters * h.ratePerLiter;
      }
      if (rec.morning.status == SlotStatus.noMilk ||
          rec.evening.status == SlotStatus.noMilk ||
          rec.night.status == SlotStatus.noMilk) {
        noMilkCount++;
      }
      if (rec.morning.status == SlotStatus.missed ||
          rec.evening.status == SlotStatus.missed ||
          rec.night.status == SlotStatus.missed) {
        missedCount++;
      }
      if (rec.morning.status == SlotStatus.pending ||
          rec.morning.status == SlotStatus.delivered) {
        forecastL += rec.morning.liters;
      }
      if (rec.evening.status == SlotStatus.pending ||
          rec.evening.status == SlotStatus.delivered) {
        forecastL += rec.evening.liters;
      }
      if (rec.night.status == SlotStatus.pending ||
          rec.night.status == SlotStatus.delivered) {
        forecastL += rec.night.liters;
      }
    }

    final filteredHouses = _houses.where((h) {
      final rec = _effectiveRecordFor(h, _selectedDate);
      switch (_timetableFilter) {
        case 'morning':
          return rec.morning.status != SlotStatus.none;
        case 'evening':
          return rec.evening.status != SlotStatus.none;
        case 'night':
          return rec.night.status != SlotStatus.none;
        case 'noMilk':
          return rec.morning.status == SlotStatus.noMilk ||
              rec.evening.status == SlotStatus.noMilk ||
              rec.night.status == SlotStatus.noMilk;
        case 'missed':
          return rec.morning.status == SlotStatus.missed ||
              rec.evening.status == SlotStatus.missed ||
              rec.night.status == SlotStatus.missed;
        default:
          return true;
      }
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 96),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: _milkCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _warmBorder),
          ),
          child: Row(
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => setState(() => _selectedDate =
                    _selectedDate.subtract(const Duration(days: 1))),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      _formatFullDate(_selectedDate),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: _dairySlate,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Forecast: ${_fmtL(forecastL)}L · Value: ₹${deliveredValue.toStringAsFixed(0)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _emerald,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      alignment: WrapAlignment.center,
                      children: [
                        _quickDateBtn('Today', _dateOnly(DateTime.now())),
                        _quickDateBtn(
                            'Tomorrow',
                            _dateOnly(DateTime.now())
                                .add(const Duration(days: 1))),
                        _quickDateBtn(
                            'Day After',
                            _dateOnly(DateTime.now())
                                .add(const Duration(days: 2))),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => setState(() =>
                    _selectedDate = _selectedDate.add(const Duration(days: 1))),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _counterTile('MORN', mornCount, const Color(0xFFFEF3C7),
                const Color(0xFFB45309)),
            const SizedBox(width: 5),
            _counterTile('EVE', eveCount, const Color(0xFFE0E7FF),
                const Color(0xFF3730A3)),
            const SizedBox(width: 5),
            _counterTile('NIGHT', nightCount, const Color(0xFFE7ECE4),
                const Color(0xFF2D3A30)),
            const SizedBox(width: 5),
            _counterTile('NO MILK', noMilkCount, const Color(0xFFFEF9C3),
                const Color(0xFF92400E)),
            const SizedBox(width: 5),
            _counterTile('MISSED', missedCount, const Color(0xFFFEE2E2),
                const Color(0xFFB91C1C)),
          ],
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _filterChip('All Houses', 'all'),
              _filterChip('Morning', 'morning'),
              _filterChip('Evening', 'evening'),
              _filterChip('Night', 'night'),
              _filterChip('No Milk', 'noMilk'),
              _filterChip('Missed', 'missed'),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Tap slot to toggle · Tap house for plan',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
              ),
            ),
            Text(
              '${filteredHouses.length} houses',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: _dairySlate,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_houses.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: _milkCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _warmBorder),
            ),
            child: Column(
              children: [
                const _CowMilkBadge(size: 56),
                const SizedBox(height: 12),
                const Text(
                  'No Houses Added Yet',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _dairySlate,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tap "+ House" to add customer door details, route, and Google Maps link.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: _emerald),
                  onPressed: () => _openAddOrEditHouseDialog(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add First House'),
                ),
              ],
            ),
          )
        else
          ...filteredHouses.map((h) {
            final rec = _effectiveRecordFor(h, _selectedDate);
            final dotCol = _dotColorForHouse(h);
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: _milkCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _warmBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: InkWell(
                      onTap: () => _openPersonProfileDialog(h),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: dotCol,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: _dairySlate,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  h.code,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  h.doorNo,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: _dairySlate,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            h.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12, color: Color(0xFF334155)),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '₹${h.ratePerLiter.toStringAsFixed(0)}/L${h.activePlan != null ? ' · ${h.activePlan!.label}' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: h.activePlan != null
                                  ? _emerald
                                  : const Color(0xFF0369A1),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    flex: 2,
                    child: _slotButton(h, SlotType.morning, rec.morning),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    flex: 2,
                    child: _slotButton(h, SlotType.evening, rec.evening),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    flex: 2,
                    child: _slotButton(h, SlotType.night, rec.night),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _quickDateBtn(String label, DateTime target) {
    final isSelected = _dateKey(_selectedDate) == _dateKey(target);
    return OutlinedButton(
      onPressed: () => setState(() => _selectedDate = target),
      style: OutlinedButton.styleFrom(
        backgroundColor: isSelected ? const Color(0xFFD1FAE5) : Colors.white,
        side: BorderSide(color: isSelected ? _emerald : _warmBorder),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: isSelected ? _emerald : _dairySlate,
        ),
      ),
    );
  }

  Widget _counterTile(String title, int count, Color bg, Color fg) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: _warmBorder),
        ),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(String label, String key) {
    final selected = _timetableFilter == key;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        selectedColor: _emerald,
        labelStyle: TextStyle(
          color: selected ? Colors.white : _dairySlate,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        onSelected: (_) => setState(() => _timetableFilter = key),
      ),
    );
  }

  Widget _slotButton(HouseCustomer h, SlotType slot, SlotEntry entry) {
    if (entry.status == SlotStatus.none) {
      return InkWell(
        onTap: () => _cycleSlotOnSelectedDate(h, slot),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 46,
          alignment: Alignment.center,
          child: const Text('—', style: TextStyle(color: Color(0xFF94A3B8))),
        ),
      );
    }

    Color bg = Colors.white;
    Color border = const Color(0xFFCBD5E1);
    Color text = _dairySlate;
    if (entry.status == SlotStatus.delivered) {
      bg = const Color(0xFFD1FAE5);
      border = _emerald;
      text = _emerald;
    } else if (entry.status == SlotStatus.noMilk) {
      bg = const Color(0xFFFEF9C3);
      border = const Color(0xFFEAB308);
      text = const Color(0xFF854D0E);
    } else if (entry.status == SlotStatus.missed) {
      bg = const Color(0xFFFEE2E2);
      border = const Color(0xFFEF4444);
      text = const Color(0xFFB91C1C);
    }

    return InkWell(
      onTap: () => _cycleSlotOnSelectedDate(h, slot),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: border),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                _statusLabel(entry.status),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: text,
                ),
              ),
            ),
            if (entry.liters > 0)
              Text(
                '${_fmtL(entry.liters)}L',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: text,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendarView() {
    final firstDay = DateTime(_calendarMonth.year, _calendarMonth.month, 1);
    final daysInMonth =
        DateTime(_calendarMonth.year, _calendarMonth.month + 1, 0).day;
    final startWeekday = firstDay.weekday % 7;
    final tmrwKey =
        _dateKey(_dateOnly(DateTime.now()).add(const Duration(days: 1)));
    final selectedNotices = _dayNoticesForDate(_selectedDate);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 96),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _milkCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _warmBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => setState(() => _calendarMonth = DateTime(
                          _calendarMonth.year, _calendarMonth.month - 1)),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          '${_monthName(_calendarMonth.month)} ${_calendarMonth.year}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: _dairySlate,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(() => _calendarMonth = DateTime(
                          _calendarMonth.year, _calendarMonth.month + 1)),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Person Dots · Tap any date for From–To Plan & Notices',
                  style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                ),
                if (_houses.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _houses.map((h) {
                        final col = _dotColorForHouse(h);
                        return Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: col,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'D${h.doorNo} ${h.name.split(' ').first}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: _dairySlate,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: startWeekday + daysInMonth,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                    childAspectRatio: 0.92,
                  ),
                  itemBuilder: (ctx, index) {
                    if (index < startWeekday) return const SizedBox.shrink();
                    final day = index - startWeekday + 1;
                    final date =
                        DateTime(_calendarMonth.year, _calendarMonth.month, day);
                    final dKey = _dateKey(date);
                    final isSelected = dKey == _dateKey(_selectedDate);
                    final isTomorrowVoiceMarked =
                        dKey == tmrwKey && _tomorrowVoiceMarks.containsKey(dKey);
                    final hasNotice = _dayNoticesForDate(date).isNotEmpty;

                    final activeDots = <Color>[];
                    for (final h in _houses) {
                      final rec = _effectiveRecordFor(h, date);
                      if (_isLeaveOrNoMilkRecord(rec) ||
                          _isMissedRecord(rec) ||
                          _isExtraOrModifiedRecord(h, rec)) {
                        activeDots.add(_dotColorForHouse(h));
                      }
                    }

                    return InkWell(
                      onTap: () {
                        setState(() => _selectedDate = date);
                        _openCalendarDateModal(date);
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 3, vertical: 4),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? _emerald
                              : (isTomorrowVoiceMarked
                                  ? const Color(0xFFECFDF5)
                                  : Colors.white),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isTomorrowVoiceMarked
                                ? _emerald
                                : (hasNotice
                                    ? const Color(0xFFF59E0B)
                                    : _warmBorder),
                            width: isTomorrowVoiceMarked ? 1.6 : 1.0,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$day',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: isSelected ? Colors.white : _dairySlate,
                              ),
                            ),
                            if (isTomorrowVoiceMarked)
                              Text(
                                'VOICE',
                                style: TextStyle(
                                  fontSize: 7,
                                  fontWeight: FontWeight.w900,
                                  color: isSelected ? Colors.white : _emerald,
                                ),
                              ),
                            const SizedBox(height: 2),
                            if (activeDots.isNotEmpty)
                              Wrap(
                                alignment: WrapAlignment.center,
                                spacing: 2,
                                runSpacing: 2,
                                children: activeDots
                                    .take(5)
                                    .map(
                                      (dotC) => Container(
                                        width: 5,
                                        height: 5,
                                        decoration: BoxDecoration(
                                          color: isSelected ? Colors.white : dotC,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _milkCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _warmBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Selected: ${_formatShortDate(_selectedDate)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: _dairySlate,
                        ),
                      ),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: _emerald),
                      onPressed: () => _openCalendarDateModal(_selectedDate),
                      child: const Text('Edit Plans'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_houses.isEmpty)
                  const Text(
                    'No houses added yet. Add a house to schedule milk plans.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  )
                else if (selectedNotices.isEmpty)
                  const Text(
                    'All houses on normal default schedule for this date.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  )
                else
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFF59E0B)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Day Notices (Leave / Missed / Extra / Voice)',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF92400E),
                          ),
                        ),
                        const SizedBox(height: 4),
                        ...selectedNotices.map(
                          (n) => Text(
                            '• $n',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF78350F),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 4),
                ..._houses.map((h) {
                  final planDesc = h.activePlan == null
                      ? 'Default Schedule'
                      : '${h.activePlan!.label} (${_formatShortDate(h.activePlan!.fromDate)} to ${_formatShortDate(h.activePlan!.toDate)})';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: _dotColorForHouse(h),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${h.code} · Door ${h.doorNo} (${h.name}): $planDesc',
                            style: const TextStyle(
                                fontSize: 12, color: Color(0xFF334155)),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityLogView() {
    final q = _logSearchQuery.trim().toLowerCase();
    final filtered = _activityLogs.where((item) {
      final matchesCategory =
          _logCategoryFilter == 'all' || item.category == _logCategoryFilter;
      final matchesSearch = q.isEmpty ||
          item.title.toLowerCase().contains(q) ||
          item.subtitle.toLowerCase().contains(q) ||
          item.badgeText.toLowerCase().contains(q) ||
          item.ownerId.toLowerCase().contains(q);
      return matchesCategory && matchesSearch;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 96),
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Activity & Delivery Log',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: _dairySlate,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Voice entries, delivery updates & future plans',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: _signOutOwnerSession,
              style: OutlinedButton.styleFrom(
                foregroundColor: _dairySlate,
                side: const BorderSide(color: _warmBorder),
              ),
              icon: const Icon(Icons.lock_outline, size: 15),
              label: const Text('Lock', style: TextStyle(fontSize: 11)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _logSearchCtrl,
          onChanged: (v) => setState(() => _logSearchQuery = v),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: Colors.white,
            hintText: 'Search logs by door, name, code, command...',
            prefixIcon: const Icon(Icons.search, size: 19),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _warmBorder),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _logCategoryChip('All (${_activityLogs.length})', 'all'),
              _logCategoryChip('Voice', 'voice'),
              _logCategoryChip('Deliveries', 'delivery'),
              _logCategoryChip('Future Plans', 'future'),
              _logCategoryChip('Status', 'status'),
              _logCategoryChip('Owner', 'owner'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: _milkCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _warmBorder),
            ),
            child: const Center(
              child: Text(
                'No matching activity logs found.',
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),
            ),
          )
        else
          ...filtered.map((item) {
            final hh = item.timestamp.hour.toString().padLeft(2, '0');
            final mm = item.timestamp.minute.toString().padLeft(2, '0');
            final linkedHouse = _findHouseById(item.houseId);
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _milkCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _warmBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD1FAE5),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          item.badgeText,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: _emerald,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${_formatShortDate(item.timestamp)} · $hh:$mm',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: _dairySlate,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${item.subtitle} · By: ${item.ownerId}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF475569),
                    ),
                  ),
                  if ((item.undoSnapshot != null &&
                          item.undoSnapshot!.isNotEmpty) ||
                      linkedHouse != null) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        if (item.undoSnapshot != null &&
                            item.undoSnapshot!.isNotEmpty)
                          OutlinedButton.icon(
                            onPressed: () => _undoLogEntry(item),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: const Color(0xFFFEF3C7),
                              foregroundColor: const Color(0xFF92400E),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 5),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: const Icon(Icons.undo, size: 13),
                            label: const Text('Undo',
                                style: TextStyle(fontSize: 11)),
                          ),
                        if (linkedHouse != null)
                          OutlinedButton.icon(
                            onPressed: () =>
                                _openPersonProfileDialog(linkedHouse),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 5),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: const Icon(Icons.search, size: 13),
                            label: const Text('Inspect',
                                style: TextStyle(fontSize: 11)),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _logCategoryChip(String label, String key) {
    final selected = _logCategoryFilter == key;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        selectedColor: _emerald,
        labelStyle: TextStyle(
          color: selected ? Colors.white : _dairySlate,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        onSelected: (_) => setState(() => _logCategoryFilter = key),
      ),
    );
  }

  Widget _buildHousesView() {
    final q = _houseSearchQuery.trim().toLowerCase();
    final filtered = _houses.where((h) {
      return q.isEmpty ||
          h.code.toLowerCase().contains(q) ||
          h.doorNo.toLowerCase().contains(q) ||
          h.name.toLowerCase().contains(q) ||
          h.phone.toLowerCase().contains(q) ||
          h.routeAddress.toLowerCase().contains(q) ||
          h.googleMapUrl.toLowerCase().contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 96),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Customer Houses',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: _dairySlate,
                ),
              ),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: _emerald),
              onPressed: () => _openAddOrEditHouseDialog(),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add House'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _houseSearchCtrl,
          onChanged: (v) => setState(() => _houseSearchQuery = v),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: Colors.white,
            hintText: 'Search by door, code, name, phone, route...',
            prefixIcon: const Icon(Icons.search, size: 19),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _warmBorder),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (_houses.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: _milkCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _warmBorder),
            ),
            child: Column(
              children: [
                const _CowMilkBadge(size: 56),
                const SizedBox(height: 12),
                const Text(
                  'Your House Directory is Empty',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _dairySlate,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tap "Add House" to enter customer details, daily liters, and individual Google Maps location.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: _emerald),
                  onPressed: () => _openAddOrEditHouseDialog(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add House'),
                ),
              ],
            ),
          )
        else
          ...filtered.map((h) {
            final houseLocUrl = _googleMapsUrlForHouse(h);
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _milkCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _warmBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => _openPersonProfileDialog(h),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 9,
                                height: 9,
                                decoration: BoxDecoration(
                                  color: _dotColorForHouse(h),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '${h.code} · Door ${h.doorNo} — ${h.name}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: _dairySlate,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (h.routeAddress.trim().isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              'Route: ${h.routeAddress}',
                              style: const TextStyle(
                                  fontSize: 11, color: Color(0xFF334155)),
                            ),
                          ],
                          const SizedBox(height: 4),
                          Text(
                            'Rate: ₹${h.ratePerLiter.toStringAsFixed(0)}/L · M:${_fmtL(h.defaultMorningL)}L E:${_fmtL(h.defaultEveningL)}L N:${_fmtL(h.defaultNightL)}L',
                            style: const TextStyle(
                                fontSize: 12, color: Color(0xFF475569)),
                          ),
                          if (h.activePlan != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Plan: ${h.activePlan!.label} (${_formatShortDate(h.activePlan!.fromDate)}–${_formatShortDate(h.activePlan!.toDate)})',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: _emerald,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Google Location · $houseLocUrl',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _openRouteInGoogleMap(h),
                    icon: const Icon(Icons.location_on, color: Color(0xFF0284C7)),
                  ),
                  IconButton(
                    tooltip: 'Custom Plan & Profile',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _openPersonProfileDialog(h),
                    icon: const Icon(Icons.event_note_outlined, color: _emerald),
                  ),
                  IconButton(
                    tooltip: 'Edit House',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _openAddOrEditHouseDialog(existing: h),
                    icon: const Icon(Icons.edit_outlined, color: _dairySlate),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildBillingView() {
    final daysInMonth =
        DateTime(_selectedDate.year, _selectedDate.month + 1, 0).day;
    double routeTotalLiters = 0.0;
    double routeTotalAmount = 0.0;

    final rows = _houses.map((h) {
      double mL = 0.0;
      double eL = 0.0;
      double nL = 0.0;
      for (int d = 1; d <= daysInMonth; d++) {
        final rec = _effectiveRecordFor(
          h,
          DateTime(_selectedDate.year, _selectedDate.month, d),
        );
        if (rec.morning.status == SlotStatus.delivered) {
          mL += rec.morning.liters;
        }
        if (rec.evening.status == SlotStatus.delivered) {
          eL += rec.evening.liters;
        }
        if (rec.night.status == SlotStatus.delivered) {
          nL += rec.night.liters;
        }
      }
      final totalLiters = mL + eL + nL;
      final amount = totalLiters * h.ratePerLiter;
      routeTotalLiters += totalLiters;
      routeTotalAmount += amount;

      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _milkCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _warmBorder),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${h.code} · Door ${h.doorNo} (${h.name})',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: _dairySlate,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'M: ${_fmtL(mL)}L · E: ${_fmtL(eL)}L · N: ${_fmtL(nL)}L | ${_fmtL(totalLiters)}L @ ₹${h.ratePerLiter.toStringAsFixed(0)}/L',
                    style:
                        const TextStyle(fontSize: 12, color: Color(0xFF475569)),
                  ),
                ],
              ),
            ),
            Text(
              '₹${amount.toStringAsFixed(0)}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: _emerald,
              ),
            ),
          ],
        ),
      );
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 96),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _milkCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _warmBorder, width: 1.4),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Billing · ${_monthName(_selectedDate.month)} ${_selectedDate.year}',
                      style: const TextStyle(
                        color: _dairySlate,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Delivered: ${_fmtL(routeTotalLiters)}L · Owner: $_ownerLoginId',
                      style: const TextStyle(
                          color: Color(0xFF64748B), fontSize: 12),
                    ),
                  ],
                ),
              ),
              Text(
                '₹${routeTotalAmount.toStringAsFixed(0)}',
                style: const TextStyle(
                  color: _emerald,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (rows.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: _milkCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _warmBorder),
            ),
            child: const Center(
              child: Text(
                'No house entries yet for monthly billing.',
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),
            ),
          )
        else
          ...rows,
      ],
    );
  }

  String _fmtL(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  String _slotLabel(SlotType s) {
    switch (s) {
      case SlotType.morning:
        return 'Morning';
      case SlotType.evening:
        return 'Evening';
      case SlotType.night:
        return 'Night';
    }
  }

  String _statusLabel(SlotStatus s) {
    switch (s) {
      case SlotStatus.none:
        return '—';
      case SlotStatus.pending:
        return 'Pending';
      case SlotStatus.delivered:
        return 'Delivered';
      case SlotStatus.noMilk:
        return 'No Milk';
      case SlotStatus.missed:
        return 'Missed';
    }
  }

  String _monthName(int m) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return months[(m - 1).clamp(0, 11)];
  }

  String _formatShortDate(DateTime d) => '${d.day} ${_monthName(d.month)}';

  String _formatFullDate(DateTime d) {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final wd = weekdays[(d.weekday - 1).clamp(0, 6)];
    return '$wd, ${d.day} ${_monthName(d.month)}, ${d.year}';
  }
=======
﻿// MilkWay customer UI: responsive Android + Web, Firebase-backed.
// Required: firebase_core, firebase_auth, cloud_firestore, cloud_functions,
// local_auth, url_launcher. Run `flutterfire configure` to create firebase_options.dart.
import 'dart:convert';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'firebase_options.dart';

const green=Color(0xFF087B42), cream=Color(0xFFFBF7EE), ink=Color(0xFF1E293B), gold=Color(0xFFD5A34D);
final auth=FirebaseAuth.instance, db=FirebaseFirestore.instance, functions=FirebaseFunctions.instance;
String dateKey(DateTime d)=>'${d.year}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
Future<dynamic> invoke(String name,Map<String,dynamic> args)async=>(await functions.httpsCallable(name).call(args)).data;
void msg(BuildContext c,Object s){if(c.mounted)ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text('$s')));}
Future<void> main()async{WidgetsFlutterBinding.ensureInitialized();await Firebase.initializeApp(options:DefaultFirebaseOptions.currentPlatform);runApp(const MilkWayApp());}
class MilkWayApp extends StatelessWidget{const MilkWayApp({super.key});@override Widget build(BuildContext c)=>MaterialApp(title:'MilkWay',debugShowCheckedModeBanner:false,theme:ThemeData(useMaterial3:true,colorSchemeSeed:green,scaffoldBackgroundColor:cream,appBarTheme:const AppBarTheme(backgroundColor:cream,foregroundColor:ink)),home:const Gate());}
class Gate extends StatelessWidget{const Gate({super.key});@override Widget build(BuildContext c)=>StreamBuilder<User?>(stream:auth.authStateChanges(),builder:(c,s){if(s.connectionState==ConnectionState.waiting)return const Waiting();if(!s.hasData)return const WelcomeScreen();return StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:db.collection('users').doc(s.data!.uid).snapshots(),builder:(c,p){if(!p.hasData)return const Waiting();final u=p.data!.data();if(u==null)return const StateMessage('Account profile not found.');if(u['role']=='customer')return CustomerShell(uid:s.data!.uid,approved:u['approved']==true);if(u['role']=='admin'&&u['approved']==true)return const RoleDashboard(role:'admin');if(u['role']=='staff'&&u['approved']==true)return const RoleDashboard(role:'staff');return const StateMessage('Awaiting Admin approval.',logout:true);});});}
class Waiting extends StatelessWidget{const Waiting({super.key});@override Widget build(BuildContext c)=>const Scaffold(body:Center(child:CircularProgressIndicator()));}
class StateMessage extends StatelessWidget{final String text;final bool logout;const StateMessage(this.text,{super.key,this.logout=false});@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('MilkWay')),body:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[Text(text),if(logout)TextButton(onPressed:auth.signOut,child:const Text('Sign out'))])));}
class Brand extends StatelessWidget{final bool large;const Brand({super.key,this.large=false});@override Widget build(BuildContext c)=>Row(mainAxisSize:MainAxisSize.min,children:[Icon(Icons.local_drink,color:green,size:large?42:26),const SizedBox(width:7),Text('MilkWay',style:TextStyle(fontSize:large?30:20,fontWeight:FontWeight.w900,color:green))]);}
class Panel extends StatelessWidget{final Widget child;const Panel({super.key,required this.child});@override Widget build(BuildContext c)=>Container(padding:const EdgeInsets.all(18),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(17),border:Border.all(color:const Color(0xFFE5DAC2))),child:child);}

// Entry screen shown before all three separate role login forms.
class WelcomeScreen extends StatelessWidget {
 const WelcomeScreen({super.key});
 @override Widget build(BuildContext context){
  final wide=MediaQuery.sizeOf(context).width>=760;
  Widget actions=Panel(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   const Center(child:Brand(large:true)),const SizedBox(height:22),
   Text('Choose how to sign in',textAlign:TextAlign.center,style:Theme.of(context).textTheme.titleLarge),const SizedBox(height:14),
   _role(context,'Admin Login',Icons.admin_panel_settings_outlined,'admin'),
   _role(context,'Delivery Staff Login',Icons.delivery_dining_outlined,'staff'),
   _role(context,'Customer Login',Icons.people_outline,'customer'),
   const SizedBox(height:12),TextButton(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const AuthScreen(role:'customer',startRegistration:true))),child:const Text('New Customer? Register')),
  ]));
  return Scaffold(body:Center(child:SingleChildScrollView(padding:const EdgeInsets.all(20),child:ConstrainedBox(constraints:BoxConstraints(maxWidth:wide?950:430),child:wide?Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Brand(large:true),const SizedBox(height:25),Text('Fresh milk delivered\nto your home',style:Theme.of(context).textTheme.headlineLarge?.copyWith(color:green,fontWeight:FontWeight.bold)),const SizedBox(height:14),const Text('One platform for customers, delivery staff and administrators.') ])),const SizedBox(width:50),Expanded(child:actions)]):actions))));
 }
 Widget _role(BuildContext c,String title,IconData icon,String role)=>Padding(padding:const EdgeInsets.only(bottom:10),child:OutlinedButton.icon(onPressed:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>AuthScreen(role:role))),icon:Icon(icon),label:Padding(padding:const EdgeInsets.symmetric(vertical:14),child:Text(title))));
}
// Role-specific landing pages. Extend these with the complete Admin and Staff modules.
// Admin and Delivery Staff modules share the same Firebase project as Customers.
class RoleDashboard extends StatefulWidget {
  final String role;
  const RoleDashboard({super.key,required this.role});
  @override State<RoleDashboard> createState()=>_RoleDashboardState();
}
class _RoleDashboardState extends State<RoleDashboard>{
  int tab=0;
  @override Widget build(BuildContext context){
    final isAdmin=widget.role=='admin';
    final labels=isAdmin?['Dashboard','Customers','Staff','Routes','More']:['Dashboard','Route','Deliveries','Calendar','More'];
    final icons=isAdmin?[Icons.dashboard_outlined,Icons.people_outline,Icons.badge_outlined,Icons.route_outlined,Icons.more_horiz]:[Icons.dashboard_outlined,Icons.route_outlined,Icons.local_shipping_outlined,Icons.calendar_month_outlined,Icons.more_horiz];
    final wide=MediaQuery.sizeOf(context).width>=760;
    final body=isAdmin?switch(tab){
      0=>const AdminOverview(),1=>const AdminCustomers(),2=>const AdminStaff(),3=>const AdminRoutes(),_=>const AdminMore()
    }:switch(tab){
      0=>const StaffOverview(),1=>const StaffRoute(),2=>const StaffDeliveries(),3=>const StaffCalendar(),_=>const StaffMore()
    };
    return Scaffold(appBar:AppBar(title:Brand(),actions:[IconButton(tooltip:'Sign out',onPressed:auth.signOut,icon:const Icon(Icons.logout))]),
      body:Row(children:[if(wide)NavigationRail(selectedIndex:tab,onDestinationSelected:(i)=>setState(()=>tab=i),labelType:NavigationRailLabelType.all,destinations:List.generate(labels.length,(i)=>NavigationRailDestination(icon:Icon(icons[i]),label:Text(labels[i])))),Expanded(child:Center(child:ConstrainedBox(constraints:BoxConstraints(maxWidth:wide?1100:650),child:body)))]),
      bottomNavigationBar:wide?null:NavigationBar(selectedIndex:tab,onDestinationSelected:(i)=>setState(()=>tab=i),destinations:List.generate(labels.length,(i)=>NavigationDestination(icon:Icon(icons[i]),label:labels[i]))));
  }
}
class PageHeader extends StatelessWidget{final String title,subtitle;const PageHeader(this.title,this.subtitle,{super.key});@override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.only(bottom:15),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight:FontWeight.bold)),Text(subtitle,style:const TextStyle(color:Colors.black54))]));}
class AdminOverview extends StatelessWidget {
 const AdminOverview({super.key});
 @override Widget build(BuildContext context)=>ListView(padding:const EdgeInsets.all(18),children:[
  const PageHeader('Admin Dashboard','Live customer, staff and delivery status'),
  _count('Customers','customers'),_count('Delivery staff','users',role:'staff'),_count('Delivery records','deliveries'),
  const SizedBox(height:16),Text('New customer registrations',style:Theme.of(context).textTheme.titleLarge),
  StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('customers').where('approved',isEqualTo:false).snapshots(),builder:(context,s){if(s.hasError)return Text('${s.error}');if(!s.hasData)return const LinearProgressIndicator();if(s.data!.docs.isEmpty)return const ListTile(title:Text('No pending registrations'));return Column(children:s.data!.docs.take(15).map((d)=>Card(child:ListTile(title:Text('${d.data()['name']??'Customer'}'),subtitle:Text('${d.data()['customerId']??d.id} - Pending approval'),trailing:TextButton(onPressed:()=>showDialog<void>(context:context,builder:(_)=>AdminCustomerEditor(id:d.id,data:d.data())),child:const Text('Review'))))).toList());}),
  const SizedBox(height:16),Text('Confirmed delivery notifications',style:Theme.of(context).textTheme.titleLarge),
  StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('deliveries').where('status',isEqualTo:'delivered').snapshots(),builder:(context,s){
   if(s.hasError)return Text('${s.error}');
   if(!s.hasData)return const LinearProgressIndicator();
   if(s.data!.docs.isEmpty)return const ListTile(title:Text('No verified deliveries yet'));
   return Column(children:s.data!.docs.take(15).map((d)=>Card(child:ListTile(leading:const Icon(Icons.verified,color:green),title:const Text('Delivery successfully completed'),subtitle:Text('Customer ${d.data()['customerId']} - ${d.data()['date']} - ${d.data()['slot']} - Token verified')))).toList());
  }),
  const SizedBox(height:16),Text('Not Received reports',style:Theme.of(context).textTheme.titleLarge),
  StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('deliveries').where('status',isEqualTo:'not_received').snapshots(),builder:(context,s){if(s.hasError)return Text('${s.error}');if(!s.hasData)return const LinearProgressIndicator();if(s.data!.docs.isEmpty)return const ListTile(title:Text('No open reports'));return Column(children:s.data!.docs.take(15).map((d)=>Card(child:ListTile(leading:const Icon(Icons.warning_amber,color:Colors.orange),title:Text('${d.data()['date']} - ${d.data()['slot']}'),subtitle:Text('Customer ${d.data()['customerId']} - Admin review required')))).toList());}),
 ]);
 Widget _count(String title,String collection,{String? role})=>StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:role==null?db.collection(collection).snapshots():db.collection(collection).where('role',isEqualTo:role).snapshots(),builder:(c,s)=>Card(child:ListTile(title:Text(title),trailing:Text('${s.data?.docs.length??'...'}',style:Theme.of(c).textTheme.titleLarge))));
}
class AdminCustomers extends StatelessWidget{const AdminCustomers({super.key});@override Widget build(BuildContext c)=>StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('customers').snapshots(),builder:(c,s){if(s.hasError)return Center(child:Text('${s.error}'));if(!s.hasData)return const Waiting();return ListView(padding:const EdgeInsets.all(18),children:[const PageHeader('Customers','Review, approve, edit and assign'),...s.data!.docs.map((d){final x=d.data();return Card(child:ListTile(title:Text('${x['name']??'Customer'} • ${x['customerId']??d.id}'),subtitle:Text('${x['address']??''}\n${x['quantity']??0} L • ${x['approved']==true?'Approved':'Pending approval'}'),isThreeLine:true,trailing:const Icon(Icons.edit_outlined),onTap:()=>showDialog<void>(context:c,builder:(_)=>AdminCustomerEditor(id:d.id,data:x))));})]);});}
class AdminCustomerEditor extends StatefulWidget{final String id;final Map<String,dynamic> data;const AdminCustomerEditor({super.key,required this.id,required this.data});@override State<AdminCustomerEditor> createState()=>_AdminCustomerEditorState();}
class _AdminCustomerEditorState extends State<AdminCustomerEditor>{late final address=TextEditingController(text:'${widget.data['address']??''}'),quantity=TextEditingController(text:'${widget.data['quantity']??1}');String? staffId;bool busy=false;
 @override void initState(){super.initState();staffId=widget.data['staffId'] as String?;}
 @override void dispose(){address.dispose();quantity.dispose();super.dispose();}
 @override Widget build(BuildContext c)=>AlertDialog(title:Text('Customer: ${widget.data['name']??''}'),content:SizedBox(width:380,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:address,decoration:const InputDecoration(labelText:'Delivery address')),TextField(controller:quantity,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Daily litres')),StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('users').where('role',isEqualTo:'staff').where('approved',isEqualTo:true).snapshots(),builder:(c,s){final staff=s.data?.docs??[];return DropdownButtonFormField<String>(value:staff.any((x)=>x.id==staffId)?staffId:null,decoration:const InputDecoration(labelText:'Assigned staff'),items:[const DropdownMenuItem(value:'',child:Text('Unassigned')),...staff.map((d)=>DropdownMenuItem(value:d.id,child:Text('${d.data()['name']??d.id}')))],onChanged:(v)=>setState(()=>staffId=v));})]))),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),FilledButton(onPressed:busy?null:()async{setState(()=>busy=true);try{final q=double.parse(quantity.text);if(q<=0||address.text.trim().isEmpty)throw Exception('Enter valid address and litres.');await invoke('approveCustomer',{'customerId':widget.id,'address':address.text.trim(),'quantity':q,'staffId':staffId==''?null:staffId});if(c.mounted)Navigator.pop(c);}catch(e){if(c.mounted)msg(c,e);}if(mounted)setState(()=>busy=false);},child:const Text('Approve / Save'))]);}
class AdminStaff extends StatelessWidget{const AdminStaff({super.key});@override Widget build(BuildContext c)=>StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('users').where('role',isEqualTo:'staff').snapshots(),builder:(c,s){if(!s.hasData)return const Waiting();return ListView(padding:const EdgeInsets.all(18),children:[const PageHeader('Delivery Staff','Licence review and account approval'),...s.data!.docs.map((d){final x=d.data();return Card(child:ListTile(title:Text('${x['name']??'Staff'} • STF-${d.id.substring(0,6).toUpperCase()}'),subtitle:Text('Licence: ${x['licenceStatus']??'Not verified'} • ${x['approved']==true?'Approved':'Pending'}'),trailing:TextButton(onPressed:x['approved']==true?null:()async{try{await invoke('approveStaff',{'staffId':d.id});if(c.mounted)msg(c,'Staff approved');}catch(e){if(c.mounted)msg(c,e);}},child:const Text('Approve'))));})]);});}
class AdminRoutes extends StatelessWidget {
 const AdminRoutes({super.key});
 @override Widget build(BuildContext context) => StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
  stream:db.collection('customers').where('approved',isEqualTo:true).snapshots(),
  builder:(context,snapshot){
   if(snapshot.hasError)return Center(child:Text('${snapshot.error}'));
   if(!snapshot.hasData)return const Waiting();
   return ListView(padding:const EdgeInsets.all(18),children:[
    const PageHeader('Route Management','Publish approved customer routes to assigned staff'),
    ...snapshot.data!.docs.map((doc){
     final data=doc.data();
     final staff='${data['staffId']??''}';
     final published=data['routePublished']==true;
     return Card(child:ListTile(
      title:Text('${data['name']??'Customer'}'),
      subtitle:Text('${data['address']??''}\nStaff: ${staff.isEmpty?'Not assigned':staff}\n${published?'Published':'Not published'}'),
      isThreeLine:true,
      leading:IconButton(icon:const Icon(Icons.map),onPressed:()=>openMap('${data['address']??''}')),
      trailing:TextButton(
       onPressed:staff.isEmpty||published?null:()async{
        try{
         await invoke('publishRoute',{'customerId':doc.id});
         if(context.mounted)msg(context,'Route published');
        }catch(error){if(context.mounted)msg(context,error);}
       },child:Text(published?'Published':'Publish')),
     ));
    }),
   ]);
  },
 );
}
// Legacy MilkRoute Voice functionality remains accessible to the Admin.
class AdminMore extends StatelessWidget{const AdminMore({super.key});@override Widget build(BuildContext c)=>ListView(padding:const EdgeInsets.all(18),children:[const PageHeader('More','Calendar approvals, billing and account'),ListTile(leading:const Icon(Icons.calendar_month),title:const Text('Calendar approvals'),onTap:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>const AdminCalendar()))),ListTile(leading:const Icon(Icons.mic),title:const Text('Original MilkRoute Voice: timetable, houses, voice and billing'),onTap:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>const MilkRouteHomePage()))),ListTile(leading:const Icon(Icons.receipt_long),title:const Text('Delivery reports and billing'),onTap:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>const AdminDeliveryHistory()))),const ListTile(leading:Icon(Icons.notifications_outlined),title:Text('Notifications: pending approvals appear in the lists')),ListTile(leading:const Icon(Icons.logout),title:const Text('Sign out'),onTap:auth.signOut)]);}
class AdminCalendar extends StatelessWidget{const AdminCalendar({super.key});@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Calendar requests')),body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('requests').snapshots(),builder:(c,s){if(!s.hasData)return const Waiting();return ListView(children:s.data!.docs.map((d)=>Card(child:ListTile(title:Text('${d.data()['date']} • ${d.data()['quantity']} litres'),subtitle:Text('Customer ${d.data()['customerId']} • ${d.data()['status']}'),trailing:d.data()['status']=='pending'?TextButton(onPressed:()async{try{await invoke('approveRequest',{'requestId':d.id});if(c.mounted)msg(c,'Request approved');}catch(e){if(c.mounted)msg(c,e);}},child:const Text('Approve')):const Icon(Icons.check_circle,color:green)))).toList());}));}
class AdminDeliveryHistory extends StatelessWidget{const AdminDeliveryHistory({super.key});@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Delivery reports')),body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('deliveries').limit(100).snapshots(),builder:(c,s){if(!s.hasData)return const Waiting();return ListView(children:s.data!.docs.map((d)=>ListTile(title:Text('${d.data()['date']} • ${d.data()['slot']}'),subtitle:Text('Customer ${d.data()['customerId']} • ${d.data()['quantity']} L'),trailing:Text('${d.data()['status']}'))).toList());}));}
class StaffOverview extends StatelessWidget{const StaffOverview({super.key});@override Widget build(BuildContext c){final uid=auth.currentUser!.uid;return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('customers').where('staffId',isEqualTo:uid).snapshots(),builder:(c,s){if(!s.hasData)return const Waiting();final rows=s.data!.docs.where((x)=>x.data()['approved']==true).toList();final litres=rows.fold<double>(0,(n,d)=>n+((d.data()['quantity'] as num?)?.toDouble()??0));return ListView(padding:const EdgeInsets.all(18),children:[const PageHeader('Staff Dashboard','Today\'s assigned deliveries'),Panel(child:Column(children:[ListTile(title:const Text('Assigned customers'),trailing:Text('${rows.length}')),ListTile(title:const Text('Total daily milk'),trailing:Text('${litres.toStringAsFixed(1)} L'))])),const SizedBox(height:16),...rows.map((d)=>ListTile(title:Text('${d.data()['name']}'),subtitle:Text('${d.data()['address']}')))]);});}}
class StaffRoute extends StatelessWidget{const StaffRoute({super.key});@override Widget build(BuildContext c){final uid=auth.currentUser!.uid;return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('customers').where('staffId',isEqualTo:uid).snapshots(),builder:(c,s){if(!s.hasData)return const Waiting();return ListView(padding:const EdgeInsets.all(18),children:[const PageHeader('Today\'s Route','Approved and assigned customers only'),...s.data!.docs.where((d)=>d.data()['approved']==true && d.data()['routePublished']==true).map((d)=>Card(child:ListTile(title:Text('${d.data()['name']} • ${d.data()['quantity']} L'),subtitle:Text('${d.data()['address']}'),trailing:IconButton(icon:const Icon(Icons.navigation,color:green),onPressed:()=>openMap('${d.data()['address']}')))))]);});}}
class StaffDeliveries extends StatelessWidget{const StaffDeliveries({super.key});@override Widget build(BuildContext c){final uid=auth.currentUser!.uid;return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('customers').where('staffId',isEqualTo:uid).snapshots(),builder:(c,s){if(!s.hasData)return const Waiting();return ListView(padding:const EdgeInsets.all(18),children:[const PageHeader('Deliveries','Token required to confirm milk handover'),...s.data!.docs.where((d)=>d.data()['approved']==true).map((d)=>Card(child:ListTile(title:Text('${d.data()['name']}'),subtitle:Text('${d.data()['quantity']} litres • ${d.data()['address']}'),trailing:TextButton(onPressed:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>StaffTokenScreen(customerId:d.id,name:'${d.data()['name']}'))),child:const Text('Verify')))))]);});}}
class StaffTokenScreen extends StatefulWidget{final String customerId,name;const StaffTokenScreen({super.key,required this.customerId,required this.name});@override State<StaffTokenScreen> createState()=>_StaffTokenScreenState();}
class _StaffTokenScreenState extends State<StaffTokenScreen>{final code=TextEditingController();String slot='morning';@override void dispose(){code.dispose();super.dispose();}
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Verify milk delivery')),body:ListView(padding:const EdgeInsets.all(18),children:[PageHeader(widget.name,'Enter the code the customer shares after receiving milk.'),DropdownButtonFormField<String>(value:slot,items:const [DropdownMenuItem(value:'morning',child:Text('Morning')),DropdownMenuItem(value:'evening',child:Text('Evening')),DropdownMenuItem(value:'night',child:Text('Night'))],onChanged:(v)=>setState(()=>slot=v??'morning')),TextField(controller:code,keyboardType:TextInputType.number,maxLength:6,decoration:const InputDecoration(labelText:'Six-digit customer token')),const SizedBox(height:16),FilledButton(onPressed:()async{try{final id='${dateKey(DateTime.now())}_${widget.customerId}_$slot';await invoke('verifyDelivery',{'deliveryId':id,'token':code.text.trim()});if(c.mounted)msg(c,'Delivery confirmed');}catch(e){if(c.mounted)msg(c,e);}},child:const Text('Verify and confirm')),const SizedBox(height:16),const Panel(child:Text('No manual Delivered bypass. If the customer reports Not Received, Admin must review the dispute.'))]));}
class StaffCalendar extends StatelessWidget{const StaffCalendar({super.key});@override Widget build(BuildContext c){final uid=auth.currentUser!.uid;return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('requests').where('staffId',isEqualTo:uid).snapshots(),builder:(c,s){if(!s.hasData)return const Waiting();return ListView(padding:const EdgeInsets.all(18),children:[const PageHeader('Staff Calendar','Approved future customer changes'),...s.data!.docs.where((d)=>d.data()['status']=='approved').map((d)=>Card(child:ListTile(title:Text('${d.data()['date']}'),subtitle:Text('${d.data()['quantity']} L • Customer ${d.data()['customerId']}'))))]);});}}
class StaffMore extends StatelessWidget{const StaffMore({super.key});@override Widget build(BuildContext c)=>ListView(padding:const EdgeInsets.all(18),children:[const PageHeader('More','Staff profile and settings'),ListTile(title:const Text('Driving licence and vehicle profile'),leading:const Icon(Icons.badge_outlined),onTap:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>const StaffLicence()))),ListTile(title:const Text('Delivery history'),leading:const Icon(Icons.history),onTap:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>const StaffHistory()))),const ListTile(title:Text('Notifications'),leading:Icon(Icons.notifications_outlined)),ListTile(title:const Text('Sign out'),leading:const Icon(Icons.logout),onTap:auth.signOut)]);}
class StaffLicence extends StatefulWidget{const StaffLicence({super.key});@override State<StaffLicence> createState()=>_StaffLicenceState();}
class _StaffLicenceState extends State<StaffLicence>{final number=TextEditingController(),vehicle=TextEditingController(),expiry=TextEditingController();@override void dispose(){number.dispose();vehicle.dispose();expiry.dispose();super.dispose();}
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Driving licence')),body:ListView(padding:const EdgeInsets.all(18),children:[const Panel(child:Text('Driving licence upload and Admin verification must be connected to a secure Firebase Storage and trusted backend workflow.')),TextField(controller:number,decoration:const InputDecoration(labelText:'Licence number')),TextField(controller:vehicle,decoration:const InputDecoration(labelText:'Vehicle class / registration')),TextField(controller:expiry,decoration:const InputDecoration(labelText:'Expiry date')),const SizedBox(height:12),OutlinedButton.icon(onPressed:null,icon:Icon(Icons.upload_file),label:Text('Document upload: backend integration required'))]));}
class StaffHistory extends StatelessWidget{const StaffHistory({super.key});@override Widget build(BuildContext c){final uid=auth.currentUser!.uid;return Scaffold(appBar:AppBar(title:const Text('Delivery history')),body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('deliveries').where('staffId',isEqualTo:uid).snapshots(),builder:(c,s){if(!s.hasData)return const Waiting();return ListView(children:s.data!.docs.map((d)=>ListTile(title:Text('${d.data()['date']} • ${d.data()['slot']}'),subtitle:Text('${d.data()['quantity']} L'),trailing:Text('${d.data()['status']}'))).toList());}));}}

class AuthScreen extends StatefulWidget{final String role;final bool startRegistration;const AuthScreen({super.key,required this.role,this.startRegistration=false});@override State<AuthScreen> createState()=>_AuthScreenState();}
class _AuthScreenState extends State<AuthScreen>{bool register=false,busy=false;final email=TextEditingController(),password=TextEditingController(),name=TextEditingController(),phone=TextEditingController(),address=TextEditingController(),litres=TextEditingController(text:'2');DateTime start=DateTime.now();String slot='morning';
 @override void initState(){super.initState();register=widget.startRegistration;}
 @override void dispose(){for(final t in [email,password,name,phone,address,litres]){t.dispose();}super.dispose();}
 Future<void> submit()async{setState(()=>busy=true);bool success=false;try{if(register){if(widget.role=='admin')throw Exception('Admin accounts must be provisioned securely.');final q=double.tryParse(litres.text);if(name.text.trim().isEmpty||phone.text.trim().isEmpty||(widget.role=='customer'&&(address.text.trim().isEmpty||q==null||q<=0)))throw Exception('Complete your details and enter valid litres.');final credential=await auth.createUserWithEmailAndPassword(email:email.text.trim(),password:password.text);final uid=credential.user!.uid;final batch=db.batch();batch.set(db.collection('users').doc(uid),{'name':name.text.trim(),'phone':phone.text.trim(),'email':email.text.trim(),'role':widget.role,'approved':false,'licenceStatus':widget.role=='staff'?'not_submitted':null,'createdAt':FieldValue.serverTimestamp()});if(widget.role=='customer')batch.set(db.collection('customers').doc(uid),{'name':name.text.trim(),'phone':phone.text.trim(),'email':email.text.trim(),'address':address.text.trim(),'quantity':q,'slot':slot,'startDate':dateKey(start),'customerId':'CUS-${uid.substring(0,6).toUpperCase()}','staffId':null,'approved':false,'createdAt':FieldValue.serverTimestamp()});await batch.commit();success=true;}else{final result=await auth.signInWithEmailAndPassword(email:email.text.trim(),password:password.text);final profile=await db.collection('users').doc(result.user!.uid).get();if(profile.data()?['role']!=widget.role){await auth.signOut();throw Exception('This account does not have ${widget.role} access.');}success=true;}}catch(e){if(mounted)msg(context,e);}if(mounted){setState(()=>busy=false);if(success)Navigator.of(context).popUntil((r)=>r.isFirst);}}
 Future<void> reset()async{if(email.text.trim().isEmpty){msg(context,'Enter your email first.');return;}try{await auth.sendPasswordResetEmail(email:email.text.trim());if(mounted)msg(context,'Password reset email sent.');}catch(e){if(mounted)msg(context,e);}}
 @override Widget build(BuildContext c)=>Scaffold(body:LayoutBuilder(builder:(c,sz){final wide=sz.maxWidth>=760;final form=Panel(child:Form(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[const Center(child:Brand(large:true)),const SizedBox(height:20),Text(register?(widget.role=='staff'?'Register Delivery Staff':'Create your account'):'${widget.role=='admin'?'Admin':widget.role=='staff'?'Delivery Staff':'Customer'} Login',style:Theme.of(c).textTheme.headlineSmall),const SizedBox(height:12),if(register)...[TextField(controller:name,decoration:const InputDecoration(labelText:'Full name',prefixIcon:Icon(Icons.person_outline))),TextField(controller:phone,keyboardType:TextInputType.phone,decoration:const InputDecoration(labelText:'Mobile number',prefixIcon:Icon(Icons.phone_outlined)))],TextField(controller:email,keyboardType:TextInputType.emailAddress,decoration:const InputDecoration(labelText:'Email',prefixIcon:Icon(Icons.email_outlined))),TextField(controller:password,obscureText:true,decoration:const InputDecoration(labelText:'Password',prefixIcon:Icon(Icons.lock_outline))),if(register&&widget.role=='customer')...[TextField(controller:address,decoration:const InputDecoration(labelText:'Delivery address',prefixIcon:Icon(Icons.location_on_outlined))),OutlinedButton.icon(onPressed:()=>openMap(address.text),icon:const Icon(Icons.map_outlined),label:const Text('Set / check map location')),DropdownButtonFormField<String>(value:slot,items:const [DropdownMenuItem(value:'morning',child:Text('Morning')),DropdownMenuItem(value:'evening',child:Text('Evening')),DropdownMenuItem(value:'night',child:Text('Night'))],onChanged:(v)=>setState(()=>slot=v??'morning'),decoration:const InputDecoration(labelText:'Delivery slot')),TextField(controller:litres,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Daily milk (litres)')),ListTile(title:Text('Start: ${dateKey(start)}'),trailing:const Icon(Icons.calendar_month),onTap:()async{final v=await showDatePicker(context:c,initialDate:start,firstDate:DateTime.now(),lastDate:DateTime.now().add(const Duration(days:365)));if(v!=null)setState(()=>start=v);})],const SizedBox(height:14),FilledButton(onPressed:busy?null:submit,child:Text(register?'Submit registration':'Sign in')),if(widget.role!='admin')TextButton(onPressed:()=>setState(()=>register=!register),child:Text(register?'Already registered? Sign in':widget.role=='staff'?'Register as Delivery Staff':'New Customer? Register')),if(!register)TextButton(onPressed:reset,child:const Text('Forgot password?')),const Text('Fingerprint unlock is optional after initial sign-in.',textAlign:TextAlign.center,style:TextStyle(fontSize:12,color:Colors.black54))])));
 return Center(child:SingleChildScrollView(padding:const EdgeInsets.all(20),child:ConstrainedBox(constraints:BoxConstraints(maxWidth:wide?1000:420),child:wide?Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Brand(large:true),const SizedBox(height:25),Text('Fresh milk delivered\nto your home',style:Theme.of(c).textTheme.headlineLarge?.copyWith(color:green,fontWeight:FontWeight.bold)),const SizedBox(height:20),const Text('One MilkWay customer account for deliveries, calendars and bills.')])),const SizedBox(width:50),Expanded(child:form)]):form)));}));}
class CustomerShell extends StatefulWidget{final String uid;final bool approved;const CustomerShell({super.key,required this.uid,required this.approved});@override State<CustomerShell> createState()=>_CustomerShellState();}
class _CustomerShellState extends State<CustomerShell>{int tab=0;final labels=['Home','Deliveries','Calendar','Profile','More'];final icons=[Icons.home_outlined,Icons.local_shipping_outlined,Icons.calendar_month_outlined,Icons.person_outline,Icons.more_horiz];
 @override Widget build(BuildContext c){final wide=MediaQuery.sizeOf(c).width>=760;Widget body=switch(tab){0=>Dashboard(uid:widget.uid,approved:widget.approved),1=>Delivery(uid:widget.uid,approved:widget.approved),2=>Calendar(uid:widget.uid,approved:widget.approved),3=>Profile(uid:widget.uid),_=>const More()};return Scaffold(appBar:AppBar(title:const Brand(),actions:[IconButton(onPressed:()=>setState(()=>tab=4),icon:const Icon(Icons.notifications_none))]),body:Row(children:[if(wide)NavigationRail(selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),labelType:NavigationRailLabelType.all,destinations:List.generate(labels.length,(i)=>NavigationRailDestination(icon:Icon(icons[i]),label:Text(labels[i])))),Expanded(child:Center(child:ConstrainedBox(constraints:BoxConstraints(maxWidth:wide?1000:600),child:body)))]),bottomNavigationBar:wide?null:NavigationBar(selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),destinations:List.generate(labels.length,(i)=>NavigationDestination(icon:Icon(icons[i]),label:labels[i]))));}}
class Dashboard extends StatelessWidget{final String uid;final bool approved;const Dashboard({super.key,required this.uid,required this.approved});@override Widget build(BuildContext c)=>StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:db.collection('customers').doc(uid).snapshots(),builder:(c,s){if(!s.hasData)return const Waiting();final d=s.data!.data()??{};return ListView(padding:const EdgeInsets.all(18),children:[Text('Welcome, ${d['name']??'Customer'}',style:Theme.of(c).textTheme.headlineSmall),const SizedBox(height:16),Panel(child:ListTile(leading:Icon(approved?Icons.verified:Icons.hourglass_top,color:approved?green:gold),title:Text(approved?'Registration approved':'CUS account - Pending approval'),subtitle:Text('Customer ID: ${d['customerId']??''}'))),const SizedBox(height:14),Panel(child:Column(children:[ListTile(title:const Text('Assigned delivery staff'),subtitle:Text('${d['staffId']??'Awaiting assignment'}')),ListTile(title:const Text('Next delivery'),subtitle:Text('${d['slot']??'morning'} - ${d['quantity']??0} litres'))])),const SizedBox(height:14),const Panel(child:Text('After receiving milk, open Deliveries and select Received to obtain your verification token.'))]);});}
class Delivery extends StatelessWidget {
 final String uid;final bool approved;
 const Delivery({super.key,required this.uid,required this.approved});
 @override Widget build(BuildContext context)=>StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(
  stream:db.collection('customers').doc(uid).snapshots(),builder:(context,profile){
   if(profile.hasError)return Center(child:Text('Customer error: ${profile.error}'));
   if(!profile.hasData)return const Waiting();
   final customer=profile.data!.data()??{};
   final slot='${customer['slot']??'morning'}';
   final id='${dateKey(DateTime.now())}_${uid}_$slot';
   return StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(
    stream:db.collection('deliveries').doc(id).snapshots(),builder:(context,s){
     if(s.hasError)return Center(child:Text('Delivery error: ${s.error}'));
     if(!s.hasData)return const Waiting();
     final data=s.data!.data()??{};
     final status='${data['status']??'pending'}';
     final q=(data['quantity'] as num?)?.toDouble()??(customer['quantity'] as num?)?.toDouble()??0;
     return ListView(padding:const EdgeInsets.all(18),children:[
      Text('Today\'s Delivery',style:Theme.of(context).textTheme.headlineSmall),const SizedBox(height:15),
      Panel(child:Column(children:[ListTile(title:Text('${slot.toUpperCase()} - $q L'),subtitle:Text('Customer ${customer['customerId']??uid}')),ListTile(title:const Text('Assigned Staff'),subtitle:Text('${customer['staffId']??'Not assigned'}')),ListTile(title:const Text('Delivery status'),subtitle:Text(status.replaceAll('_',' ').toUpperCase()))])),
      const SizedBox(height:15),
      if(!approved)const Panel(child:Text('Your registration is pending Admin approval.'))
      else if(customer['staffId']==null)const Panel(child:Text('Admin has not assigned delivery staff yet.'))
      else if(status=='delivered')const Panel(child:ListTile(leading:Icon(Icons.verified,color:green),title:Text('Received - token verified'),subtitle:Text('Your delivery receipt is confirmed.')))
      else if(status=='not_received')const Panel(child:ListTile(leading:Icon(Icons.report_problem,color:Colors.orange),title:Text('Not Received'),subtitle:Text('Report submitted. Admin review required.')))
      else ...[
       Text('Did you receive your milk?',style:Theme.of(context).textTheme.titleLarge),const SizedBox(height:12),
       FilledButton.icon(onPressed:()async{try{
        final result=await invoke('confirmReceived',{'deliveryId':id});
        if(context.mounted)showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Your one-time delivery token'),content:Column(mainAxisSize:MainAxisSize.min,children:[Text('${result['token']}',style:const TextStyle(fontSize:34,fontWeight:FontWeight.bold,color:green)),const SizedBox(height:8),const Text('Share this code only after receiving your milk. Staff must verify it before delivery is completed.')]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Close'))]));
       }catch(e){if(context.mounted)msg(context,e);}},icon:const Icon(Icons.check_circle_outline),label:Text(status=='awaiting_verification'?'Generate replacement token':'Received')),
       OutlinedButton.icon(onPressed:()async{try{await invoke('reportNotReceived',{'deliveryId':id});if(context.mounted)msg(context,'Not Received reported to Admin.');}catch(e){if(context.mounted)msg(context,e);}},icon:const Icon(Icons.warning_amber),label:const Text('Not Received')),
       if(status=='awaiting_verification')const Text('Awaiting staff verification. A new token invalidates the previous one.',style:TextStyle(color:Colors.orange)),
      ],
      const SizedBox(height:22),Text('Delivery History',style:Theme.of(context).textTheme.titleLarge),
      OutlinedButton.icon(onPressed:()=>openMap('${customer['address']??''}'),icon:const Icon(Icons.map_outlined),label:const Text('Open my delivery address in Google Maps')),
      DeliveryRecords(uid:uid),
     ]);
    });
  });
}
class Calendar extends StatefulWidget{final String uid;final bool approved;const Calendar({super.key,required this.uid,required this.approved});@override State<Calendar> createState()=>_CalendarState();}
class _CalendarState extends State<Calendar>{DateTime selected=DateTime.now().add(const Duration(days:1));String kind='extra';final litres=TextEditingController(text:'3');@override void dispose(){litres.dispose();super.dispose();}
 @override Widget build(BuildContext c)=>ListView(padding:const EdgeInsets.all(18),children:[Text('Delivery Calendar',style:Theme.of(c).textTheme.headlineSmall),CalendarDatePicker(initialDate:selected,firstDate:DateTime.now(),lastDate:DateTime.now().add(const Duration(days:365)),onDateChanged:(d)=>setState(()=>selected=d)),Panel(child:Column(children:[Text('Request for ${dateKey(selected)}'),DropdownButtonFormField<String>(value:kind,items:const [DropdownMenuItem(value:'extra',child:Text('Extra milk')),DropdownMenuItem(value:'less',child:Text('Less milk')),DropdownMenuItem(value:'none',child:Text('No milk'))],onChanged:(v)=>setState(()=>kind=v??'extra')),if(kind!='none')TextField(controller:litres,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Total litres requested')),const SizedBox(height:10),FilledButton(onPressed:widget.approved?()async{try{final q=kind=='none'?0:double.parse(litres.text);if(q<0)throw Exception('Invalid quantity');await db.collection('requests').add({'customerId':widget.uid,'date':dateKey(selected),'quantity':q,'type':kind,'status':'pending','createdAt':FieldValue.serverTimestamp()});if(c.mounted)msg(c,'Sent for Admin approval');}catch(e){if(c.mounted)msg(c,e);}}:null,child:const Text('Request change'))])),const SizedBox(height:15),StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('requests').where('customerId',isEqualTo:widget.uid).snapshots(),builder:(c,s)=>!s.hasData?const LinearProgressIndicator():Column(children:s.data!.docs.map((d)=>ListTile(title:Text('${d.data()['date']} - ${d.data()['quantity']} L'),subtitle:Text('${d.data()['status']}'))).toList()))]);}
class Profile extends StatelessWidget{final String uid;const Profile({super.key,required this.uid});@override Widget build(BuildContext c)=>StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:db.collection('customers').doc(uid).snapshots(),builder:(c,s){if(!s.hasData)return const Waiting();final d=s.data!.data()??{};return ListView(padding:const EdgeInsets.all(18),children:[Text('My Profile',style:Theme.of(c).textTheme.headlineSmall),Panel(child:Column(children:[ListTile(title:Text('${d['name']??''}'),subtitle:Text('${d['customerId']??''}')),ListTile(title:const Text('Mobile'),subtitle:Text('${d['phone']??''}')),ListTile(title:const Text('Address'),subtitle:Text('${d['address']??''}')),ListTile(title:const Text('Assigned staff'),subtitle:Text('${d['staffId']??'Not assigned'}'))]))]);});}
class DeliveryRecords extends StatelessWidget {
 final String uid;const DeliveryRecords({super.key,required this.uid});
 @override Widget build(BuildContext context)=>StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
  stream:db.collection('deliveries').where('customerId',isEqualTo:uid).snapshots(),builder:(context,s){
   if(s.hasError)return Text('Unable to load delivery history: ${s.error}');
   if(!s.hasData)return const LinearProgressIndicator();
   final docs=s.data!.docs.toList()..sort((a,b)=>'${b.data()['date']}'.compareTo('${a.data()['date']}'));
   if(docs.isEmpty)return const ListTile(title:Text('No delivery records yet'));
   return Column(children:docs.take(60).map((d){final x=d.data();final status='${x['status']??'pending'}';return Card(child:ListTile(leading:Icon(status=='delivered'?Icons.verified:Icons.local_shipping_outlined,color:status=='delivered'?green:Colors.orange),title:Text('${x['date']??''} - ${x['slot']??''}'),subtitle:Text('${x['quantity']??0} L'),trailing:Text(status.replaceAll('_',' '))));}).toList());
  });
}
class CustomerHistoryPage extends StatelessWidget {
 final String uid;const CustomerHistoryPage({super.key,required this.uid});
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Delivery confirmations')),body:ListView(padding:const EdgeInsets.all(16),children:[DeliveryRecords(uid:uid)]));
}
class CustomerBillingPage extends StatelessWidget {
 final String uid;const CustomerBillingPage({super.key,required this.uid});
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Bills & payments')),body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('deliveries').where('customerId',isEqualTo:uid).snapshots(),builder:(context,s){
  if(s.hasError)return Center(child:Text('${s.error}'));if(!s.hasData)return const Waiting();
  final month=dateKey(DateTime.now()).substring(0,7);
  final delivered=s.data!.docs.where((d)=>'${d.data()['date']??''}'.startsWith(month)&&d.data()['status']=='delivered').toList();
  final total=delivered.fold<double>(0,(n,d)=>n+((d.data()['quantity'] as num?)?.toDouble()??0));
  return ListView(padding:const EdgeInsets.all(18),children:[Panel(child:Column(children:[ListTile(title:Text('Month: $month'),subtitle:const Text('Only verified deliveries count toward consumption.')),ListTile(title:const Text('Confirmed deliveries'),trailing:Text('${delivered.length}')),ListTile(title:const Text('Delivered milk'),trailing:Text('${total.toStringAsFixed(2)} L'))])),const SizedBox(height:15),const Panel(child:Text('Amount payable requires an Admin-configured rate per litre, discounts and billing rules. No amount is guessed here.'))]);
 }));
}
class CustomerNotificationsPage extends StatelessWidget {
 final String uid;const CustomerNotificationsPage({super.key,required this.uid});
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Notifications & status')),body:ListView(padding:const EdgeInsets.all(18),children:[const Text('Your latest approvals and deliveries update automatically.'),StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:db.collection('customers').doc(uid).snapshots(),builder:(context,s){if(!s.hasData)return const LinearProgressIndicator();final d=s.data!.data()??{};return ListTile(leading:Icon(d['approved']==true?Icons.verified:Icons.hourglass_top,color:green),title:Text(d['approved']==true?'Registration approved':'Registration awaiting approval'),subtitle:Text('Assigned staff: ${d['staffId']??'Pending'}'));}),const Divider(),DeliveryRecords(uid:uid)]));
}
class BiometricPreference extends StatefulWidget{const BiometricPreference({super.key});@override State<BiometricPreference> createState()=>_BiometricPreferenceState();}
class _BiometricPreferenceState extends State<BiometricPreference>{bool enabled=false;
 @override void initState(){super.initState();load();}
 Future<void> load()async{final p=await SharedPreferences.getInstance();if(mounted)setState(()=>enabled=p.getBool('milkway_biometric_${auth.currentUser?.uid}')??false);}
 Future<void> change(bool value)async{try{if(value){final enrolled=await LocalAuthentication().getAvailableBiometrics();if(enrolled.isEmpty)throw Exception('No enrolled biometrics found on this device.');final ok=await LocalAuthentication().authenticate(localizedReason:'Enable MilkWay fingerprint unlock',biometricOnly:true);if(!ok)return;}final p=await SharedPreferences.getInstance();await p.setBool('milkway_biometric_${auth.currentUser?.uid}',value);if(mounted)setState(()=>enabled=value);}catch(e){if(mounted)msg(context,e);}}
 @override Widget build(BuildContext context)=>SwitchListTile(title:const Text('Enable fingerprint option'),subtitle:const Text('Stores your preference. A secure startup unlock gate still needs integration.'),value:enabled,onChanged:change);
}
class More extends StatelessWidget{const More({super.key});
 @override Widget build(BuildContext context){final uid=auth.currentUser?.uid;return ListView(padding:const EdgeInsets.all(18),children:[Text('More',style:Theme.of(context).textTheme.headlineSmall),
  Card(child:ListTile(leading:const Icon(Icons.verified_outlined),title:const Text('Delivery confirmations'),trailing:const Icon(Icons.chevron_right),onTap:uid==null?null:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>CustomerHistoryPage(uid:uid))))),
  Card(child:ListTile(leading:const Icon(Icons.notifications_outlined),title:const Text('Notifications'),trailing:const Icon(Icons.chevron_right),onTap:uid==null?null:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>CustomerNotificationsPage(uid:uid))))),
  Card(child:ListTile(leading:const Icon(Icons.receipt_long),title:const Text('Bills & payments'),trailing:const Icon(Icons.chevron_right),onTap:uid==null?null:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>CustomerBillingPage(uid:uid))))),
  const Card(child:ListTile(leading:Icon(Icons.language),title:Text('Language'),subtitle:Text('English; Tamil and Telugu localization planned'))),
  const Card(child:ListTile(leading:Icon(Icons.help_outline),title:Text('Help & support'),subtitle:Text('Contact your milk delivery Admin'))),
  const Card(child:BiometricPreference()),
  Card(child:ListTile(leading:const Icon(Icons.logout),title:const Text('Sign out'),onTap:auth.signOut)),
 ]);}
}
Future<void> openMap(String address) async {
  final destination = address.trim();
  if (destination.isEmpty) return;
  final uri = Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'destination': destination,
    'travelmode': 'driving',
  });
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    await launchUrl(uri, mode: LaunchMode.platformDefault);
  }
}

// Original user-provided MilkRoute Voice implementation (preserved).
const Color _creamBg = Color(0xFFFBF7EE);
const Color _milkCard = Color(0xFFFFFCF7);
const Color _headerWarmCream = Color(0xFFF6F1E6);
const Color _warmBorder = Color(0xFFE5DAC2);
const Color _emerald = Color(0xFF15803D);
const Color _dairySlate = Color(0xFF1E293B);

const List<Color> _personDotPalette = [
  Color(0xFF15803D),
  Color(0xFF0284C7),
  Color(0xFFD97706),
  Color(0xFF7C3AED),
  Color(0xFFDC2626),
  Color(0xFF0D9488),
  Color(0xFFDB2777),
  Color(0xFF4F46E5),
];

const String _appLogoAssetPath = 'assets/images/milkroute_cow_logo.png';

const String _housesKey = 'milkroute_fresh_houses_v2';
const String _recordsKey = 'milkroute_fresh_records_v2';
const String _activityLogKey = 'milkroute_fresh_activity_log_v2';
const String _ownerIdKey = 'milkroute_fresh_owner_id_v2';
const String _ownerSessionKey = 'milkroute_fresh_owner_signed_in_v2';
const String _usersMapKey = 'milkroute_fresh_users_map_v2';
const String _voiceLangKey = 'milkroute_fresh_voice_lang_v2';
const String _tomorrowVoiceMarksKey = 'milkroute_fresh_tomorrow_voice_marks_v2';

const Map<String, String> _voiceLangLabels = {
  'en_IN': 'English',
  'ta_IN': 'தமிழ்',
  'te_IN': 'తెలుగు',
};

const Map<String, List<String>> _localeCandidatesByVoiceLang = {
  'en_IN': ['en_IN', 'en-IN', 'en_US', 'en-US', 'en'],
  'ta_IN': ['ta_IN', 'ta-IN', 'ta'],
  'te_IN': ['te_IN', 'te-IN', 'te'],
};

void legacyMilkRouteMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MilkRouteVoiceApp());
}

class MilkRouteVoiceApp extends StatelessWidget {
  const MilkRouteVoiceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MilkRoute Voice',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _emerald,
          surface: _creamBg,
        ),
        scaffoldBackgroundColor: _creamBg,
      ),
      home: const MilkRouteHomePage(),
    );
  }
}

enum SlotType { morning, evening, night }

enum SlotStatus { none, pending, delivered, noMilk, missed }

enum PlanPreset {
  defaultPlan,
  noMilk,
  morningOnly,
  eveningOnly,
  nightOnly,
  extraHalfL,
  extraOneL,
  lessHalfL,
  extraTwoL,
}

class CustomSchedulePlan {
  final PlanPreset preset;
  final DateTime fromDate;
  final DateTime toDate;
  final String label;

  const CustomSchedulePlan({
    required this.preset,
    required this.fromDate,
    required this.toDate,
    required this.label,
  });

  Map<String, dynamic> toJson() => {
        'preset': preset.name,
        'fromDate': fromDate.toIso8601String(),
        'toDate': toDate.toIso8601String(),
        'label': label,
      };

  factory CustomSchedulePlan.fromJson(Map<String, dynamic> json) {
    final presetName = json['preset']?.toString() ?? 'defaultPlan';
    final matched = PlanPreset.values.firstWhere(
      (p) => p.name == presetName,
      orElse: () => PlanPreset.defaultPlan,
    );
    return CustomSchedulePlan(
      preset: matched,
      fromDate:
          DateTime.tryParse(json['fromDate']?.toString() ?? '') ?? DateTime.now(),
      toDate:
          DateTime.tryParse(json['toDate']?.toString() ?? '') ?? DateTime.now(),
      label: json['label']?.toString() ?? 'Custom Plan',
    );
  }
}

class HouseCustomer {
  final String id;
  final String code;
  final String doorNo;
  final String name;
  final String phone;
  final String routeAddress;
  final String googleMapUrl;
  final double ratePerLiter;
  final double defaultMorningL;
  final double defaultEveningL;
  final double defaultNightL;
  final CustomSchedulePlan? activePlan;

  const HouseCustomer({
    required this.id,
    required this.code,
    required this.doorNo,
    required this.name,
    required this.phone,
    this.routeAddress = '',
    this.googleMapUrl = '',
    required this.ratePerLiter,
    required this.defaultMorningL,
    required this.defaultEveningL,
    required this.defaultNightL,
    this.activePlan,
  });

  HouseCustomer copyWith({
    String? id,
    String? code,
    String? doorNo,
    String? name,
    String? phone,
    String? routeAddress,
    String? googleMapUrl,
    double? ratePerLiter,
    double? defaultMorningL,
    double? defaultEveningL,
    double? defaultNightL,
    CustomSchedulePlan? activePlan,
    bool clearPlan = false,
  }) {
    return HouseCustomer(
      id: id ?? this.id,
      code: code ?? this.code,
      doorNo: doorNo ?? this.doorNo,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      routeAddress: routeAddress ?? this.routeAddress,
      googleMapUrl: googleMapUrl ?? this.googleMapUrl,
      ratePerLiter: ratePerLiter ?? this.ratePerLiter,
      defaultMorningL: defaultMorningL ?? this.defaultMorningL,
      defaultEveningL: defaultEveningL ?? this.defaultEveningL,
      defaultNightL: defaultNightL ?? this.defaultNightL,
      activePlan: clearPlan ? null : (activePlan ?? this.activePlan),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'code': code,
        'doorNo': doorNo,
        'name': name,
        'phone': phone,
        'routeAddress': routeAddress,
        'googleMapUrl': googleMapUrl,
        'ratePerLiter': ratePerLiter,
        'defaultMorningL': defaultMorningL,
        'defaultEveningL': defaultEveningL,
        'defaultNightL': defaultNightL,
        'activePlan': activePlan?.toJson(),
      };

  factory HouseCustomer.fromJson(Map<String, dynamic> json) => HouseCustomer(
        id: json['id']?.toString() ?? '',
        code: json['code']?.toString() ?? '#101',
        doorNo: json['doorNo']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        phone: json['phone']?.toString() ?? '',
        routeAddress: json['routeAddress']?.toString() ?? '',
        googleMapUrl: json['googleMapUrl']?.toString() ?? '',
        ratePerLiter: (json['ratePerLiter'] as num?)?.toDouble() ?? 44.0,
        defaultMorningL: (json['defaultMorningL'] as num?)?.toDouble() ?? 0.0,
        defaultEveningL: (json['defaultEveningL'] as num?)?.toDouble() ?? 0.0,
        defaultNightL: (json['defaultNightL'] as num?)?.toDouble() ?? 0.0,
        activePlan: json['activePlan'] is Map
            ? CustomSchedulePlan.fromJson(
                Map<String, dynamic>.from(json['activePlan'] as Map))
            : null,
      );
}

class SlotEntry {
  final SlotStatus status;
  final double liters;
  final String? updatedBy;

  const SlotEntry({
    this.status = SlotStatus.none,
    this.liters = 0.0,
    this.updatedBy,
  });

  SlotEntry copyWith({
    SlotStatus? status,
    double? liters,
    String? updatedBy,
  }) {
    return SlotEntry(
      status: status ?? this.status,
      liters: liters ?? this.liters,
      updatedBy: updatedBy ?? this.updatedBy,
    );
  }

  Map<String, dynamic> toJson() => {
        'status': status.name,
        'liters': liters,
        'updatedBy': updatedBy,
      };

  factory SlotEntry.fromJson(Map<String, dynamic> json) {
    final statusName = json['status']?.toString() ?? 'none';
    final matched = SlotStatus.values.firstWhere(
      (s) => s.name == statusName,
      orElse: () => SlotStatus.none,
    );
    return SlotEntry(
      status: matched,
      liters: (json['liters'] as num?)?.toDouble() ?? 0.0,
      updatedBy: json['updatedBy']?.toString(),
    );
  }
}

class DayHouseRecord {
  final SlotEntry morning;
  final SlotEntry evening;
  final SlotEntry night;

  const DayHouseRecord({
    this.morning = const SlotEntry(),
    this.evening = const SlotEntry(),
    this.night = const SlotEntry(),
  });

  DayHouseRecord copyWith({
    SlotEntry? morning,
    SlotEntry? evening,
    SlotEntry? night,
  }) {
    return DayHouseRecord(
      morning: morning ?? this.morning,
      evening: evening ?? this.evening,
      night: night ?? this.night,
    );
  }

  Map<String, dynamic> toJson() => {
        'morning': morning.toJson(),
        'evening': evening.toJson(),
        'night': night.toJson(),
      };

  factory DayHouseRecord.fromJson(Map<String, dynamic> json) => DayHouseRecord(
        morning: json['morning'] is Map
            ? SlotEntry.fromJson(Map<String, dynamic>.from(json['morning']))
            : const SlotEntry(),
        evening: json['evening'] is Map
            ? SlotEntry.fromJson(Map<String, dynamic>.from(json['evening']))
            : const SlotEntry(),
        night: json['night'] is Map
            ? SlotEntry.fromJson(Map<String, dynamic>.from(json['night']))
            : const SlotEntry(),
      );
}

class ActivityLogEntry {
  final String id;
  final DateTime timestamp;
  final String category;
  final String badgeText;
  final String title;
  final String subtitle;
  final String? houseId;
  final String ownerId;
  final Map<String, Map<String, dynamic>>? undoSnapshot;

  const ActivityLogEntry({
    required this.id,
    required this.timestamp,
    required this.category,
    required this.badgeText,
    required this.title,
    required this.subtitle,
    this.houseId,
    this.ownerId = 'GAUT_01',
    this.undoSnapshot,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'timestamp': timestamp.toIso8601String(),
        'category': category,
        'badgeText': badgeText,
        'title': title,
        'subtitle': subtitle,
        'houseId': houseId,
        'ownerId': ownerId,
        'undoSnapshot': undoSnapshot,
      };

  factory ActivityLogEntry.fromJson(Map<String, dynamic> json) {
    Map<String, Map<String, dynamic>>? parsedSnap;
    if (json['undoSnapshot'] is Map) {
      final rawSnap = Map<String, dynamic>.from(json['undoSnapshot'] as Map);
      parsedSnap = rawSnap.map((dateKey, innerVal) {
        final innerMap = Map<String, dynamic>.from(innerVal as Map);
        return MapEntry(
          dateKey,
          innerMap.map(
            (houseId, recVal) =>
                MapEntry(houseId, Map<String, dynamic>.from(recVal as Map)),
          ),
        );
      });
    }
    return ActivityLogEntry(
      id: json['id']?.toString() ?? '',
      timestamp:
          DateTime.tryParse(json['timestamp']?.toString() ?? '') ?? DateTime.now(),
      category: json['category']?.toString() ?? 'status',
      badgeText: json['badgeText']?.toString() ?? 'UPDATE',
      title: json['title']?.toString() ?? '',
      subtitle: json['subtitle']?.toString() ?? '',
      houseId: json['houseId']?.toString(),
      ownerId: json['ownerId']?.toString() ?? 'GAUT_01',
      undoSnapshot: parsedSnap,
    );
  }
}

class _ParsedVoicePlan {
  final String originalCommand;
  final HouseCustomer targetHouse;
  final DateTime startDate;
  final DateTime endDate;
  final DateTime resumeDate;
  final int daysCount;
  final String actionSummary;
  final String spokenConfirmation;
  final bool isNoMilk;
  final bool isAdditive;
  final bool markDelivered;
  final SlotType? targetSlot;
  final double? parsedLiters;
  final Map<String, DayHouseRecord> plannedRecordsByDateKey;

  const _ParsedVoicePlan({
    required this.originalCommand,
    required this.targetHouse,
    required this.startDate,
    required this.endDate,
    required this.resumeDate,
    required this.daysCount,
    required this.actionSummary,
    required this.spokenConfirmation,
    required this.isNoMilk,
    required this.isAdditive,
    required this.markDelivered,
    required this.targetSlot,
    required this.parsedLiters,
    required this.plannedRecordsByDateKey,
  });
}

class _CowMilkBadge extends StatelessWidget {
  final double size;

  const _CowMilkBadge({this.size = 44});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.05),
      decoration: BoxDecoration(
        color: const Color(0xFFF3ECE0),
        borderRadius: BorderRadius.circular(size * 0.25),
        border: Border.all(color: _warmBorder, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x141E293B),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.20),
        child: Image.asset(
          _appLogoAssetPath,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => CustomPaint(
            painter: _FallbackCowMilkPainter(),
            size: Size.square(size * 0.90),
          ),
        ),
      ),
    );
  }
}

class _FallbackCowMilkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    const brownStroke = Color(0xFF5A3E36);
    const brownPatch = Color(0xFF8C6B5D);
    const pinkSnout = Color(0xFFF3B7BA);
    const earInnerPink = Color(0xFFF5C9C9);
    const hornYellow = Color(0xFFFDE49E);
    const bottleBlue = Color(0xFF426E8C);
    const bottleGlass = Color(0xFFDCEBF7);

    final stroke = Paint()
      ..color = brownStroke
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.036
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final leftHorn = Path()
      ..moveTo(w * 0.27, h * 0.30)
      ..quadraticBezierTo(w * 0.21, h * 0.16, w * 0.28, h * 0.14)
      ..quadraticBezierTo(w * 0.33, h * 0.19, w * 0.33, h * 0.28)
      ..close();
    canvas.drawPath(leftHorn, Paint()..color = hornYellow);
    canvas.drawPath(leftHorn, stroke);

    final rightHorn = Path()
      ..moveTo(w * 0.51, h * 0.28)
      ..quadraticBezierTo(w * 0.51, h * 0.19, w * 0.56, h * 0.14)
      ..quadraticBezierTo(w * 0.63, h * 0.16, w * 0.57, h * 0.30)
      ..close();
    canvas.drawPath(rightHorn, Paint()..color = hornYellow);
    canvas.drawPath(rightHorn, stroke);

    final leftEarOuter = Path()
      ..moveTo(w * 0.23, h * 0.33)
      ..quadraticBezierTo(w * 0.08, h * 0.31, w * 0.09, h * 0.38)
      ..quadraticBezierTo(w * 0.12, h * 0.46, w * 0.22, h * 0.43)
      ..close();
    canvas.drawPath(leftEarOuter, Paint()..color = brownPatch);
    canvas.drawPath(leftEarOuter, stroke);

    final leftEarInner = Path()
      ..moveTo(w * 0.21, h * 0.36)
      ..quadraticBezierTo(w * 0.13, h * 0.35, w * 0.13, h * 0.38)
      ..quadraticBezierTo(w * 0.15, h * 0.42, w * 0.21, h * 0.40)
      ..close();
    canvas.drawPath(leftEarInner, Paint()..color = earInnerPink);

    final rightEarOuter = Path()
      ..moveTo(w * 0.61, h * 0.33)
      ..quadraticBezierTo(w * 0.76, h * 0.31, w * 0.75, h * 0.38)
      ..quadraticBezierTo(w * 0.72, h * 0.46, w * 0.62, h * 0.43)
      ..close();
    canvas.drawPath(rightEarOuter, Paint()..color = brownPatch);
    canvas.drawPath(rightEarOuter, stroke);

    final rightEarInner = Path()
      ..moveTo(w * 0.63, h * 0.36)
      ..quadraticBezierTo(w * 0.71, h * 0.35, w * 0.71, h * 0.38)
      ..quadraticBezierTo(w * 0.69, h * 0.42, w * 0.63, h * 0.40)
      ..close();
    canvas.drawPath(rightEarInner, Paint()..color = earInnerPink);

    final headPath = Path()
      ..moveTo(w * 0.25, h * 0.31)
      ..quadraticBezierTo(w * 0.42, h * 0.23, w * 0.59, h * 0.31)
      ..quadraticBezierTo(w * 0.64, h * 0.47, w * 0.61, h * 0.62)
      ..quadraticBezierTo(w * 0.42, h * 0.72, w * 0.23, h * 0.62)
      ..quadraticBezierTo(w * 0.20, h * 0.47, w * 0.25, h * 0.31)
      ..close();

    canvas.save();
    canvas.clipPath(headPath);
    canvas.drawPath(headPath, Paint()..color = const Color(0xFFFFFDF9));

    final patchPath = Path()
      ..moveTo(w * 0.46, h * 0.24)
      ..quadraticBezierTo(w * 0.66, h * 0.26, w * 0.66, h * 0.56)
      ..quadraticBezierTo(w * 0.51, h * 0.57, w * 0.46, h * 0.44)
      ..quadraticBezierTo(w * 0.44, h * 0.33, w * 0.46, h * 0.24)
      ..close();
    canvas.drawPath(patchPath, Paint()..color = brownPatch);
    canvas.restore();

    canvas.drawPath(headPath, stroke);

    final eyePaint = Paint()..color = brownStroke;
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(w * 0.33, h * 0.44),
          width: w * 0.042,
          height: h * 0.058),
      eyePaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(w * 0.52, h * 0.44),
          width: w * 0.042,
          height: h * 0.058),
      eyePaint,
    );

    final snoutRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.21, h * 0.52, w * 0.42, h * 0.24),
      Radius.circular(w * 0.12),
    );
    canvas.drawRRect(snoutRect, Paint()..color = pinkSnout);
    canvas.drawRRect(snoutRect, stroke);

    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(w * 0.34, h * 0.61),
          width: w * 0.032,
          height: h * 0.044),
      eyePaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(w * 0.50, h * 0.61),
          width: w * 0.032,
          height: h * 0.044),
      eyePaint,
    );
    canvas.drawArc(
      Rect.fromLTWH(w * 0.35, h * 0.64, w * 0.14, h * 0.07),
      0.15,
      2.84,
      false,
      stroke,
    );

    final bottleStroke = Paint()
      ..color = bottleBlue
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.034
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final bottleBody = Path()
      ..moveTo(w * 0.66, h * 0.52)
      ..lineTo(w * 0.78, h * 0.52)
      ..lineTo(w * 0.78, h * 0.56)
      ..quadraticBezierTo(w * 0.83, h * 0.59, w * 0.83, h * 0.64)
      ..lineTo(w * 0.83, h * 0.81)
      ..quadraticBezierTo(w * 0.83, h * 0.85, w * 0.79, h * 0.85)
      ..lineTo(w * 0.65, h * 0.85)
      ..quadraticBezierTo(w * 0.61, h * 0.85, w * 0.61, h * 0.81)
      ..lineTo(w * 0.61, h * 0.64)
      ..quadraticBezierTo(w * 0.61, h * 0.59, w * 0.66, h * 0.56)
      ..close();

    canvas.drawPath(bottleBody, Paint()..color = bottleGlass);
    final milkFill = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.635, h * 0.65, w * 0.17, h * 0.175),
      Radius.circular(w * 0.025),
    );
    canvas.drawRRect(milkFill, Paint()..color = const Color(0xFFFFFDF9));
    canvas.drawPath(bottleBody, bottleStroke);

    final capRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.645, h * 0.475, w * 0.15, h * 0.045),
      Radius.circular(w * 0.018),
    );
    canvas.drawRRect(capRect, Paint()..color = bottleGlass);
    canvas.drawRRect(capRect, bottleStroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CowThemeBackground extends StatelessWidget {
  final Widget child;

  const _CowThemeBackground({required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(painter: _CreamWavePatternPainter()),
        ),
        child,
      ],
    );
  }
}

class _CreamWavePatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = _creamBg,
    );

    final softWaveFill = Paint()
      ..color = const Color(0xFFF2EAD8).withValues(alpha: 0.62)
      ..style = PaintingStyle.fill;

    final subtleCurveStroke = Paint()
      ..color = const Color(0xFFE5DAC2).withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25;

    final dairyAccent = Paint()
      ..color = const Color(0xFFE7DEC8).withValues(alpha: 0.70)
      ..style = PaintingStyle.fill;

    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(size.width * 0.24, 0)
        ..cubicTo(
          size.width * 0.16,
          size.height * 0.24,
          size.width * 0.28,
          size.height * 0.52,
          size.width * 0.14,
          size.height,
        )
        ..lineTo(0, size.height)
        ..close(),
      softWaveFill,
    );

    canvas.drawPath(
      Path()
        ..moveTo(size.width * 0.26, 0)
        ..cubicTo(
          size.width * 0.19,
          size.height * 0.26,
          size.width * 0.31,
          size.height * 0.54,
          size.width * 0.18,
          size.height,
        ),
      subtleCurveStroke,
    );

    canvas.drawPath(
      Path()
        ..moveTo(size.width, 0)
        ..lineTo(size.width * 0.76, 0)
        ..cubicTo(
          size.width * 0.84,
          size.height * 0.28,
          size.width * 0.72,
          size.height * 0.58,
          size.width * 0.86,
          size.height,
        )
        ..lineTo(size.width, size.height)
        ..close(),
      softWaveFill,
    );

    canvas.drawPath(
      Path()
        ..moveTo(size.width * 0.74, 0)
        ..cubicTo(
          size.width * 0.81,
          size.height * 0.30,
          size.width * 0.69,
          size.height * 0.60,
          size.width * 0.82,
          size.height,
        ),
      subtleCurveStroke,
    );

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.08, size.height * 0.22),
        width: size.width * 0.09,
        height: size.height * 0.07,
      ),
      dairyAccent,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.91, size.height * 0.74),
        width: size.width * 0.10,
        height: size.height * 0.08,
      ),
      dairyAccent,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class MilkRouteHomePage extends StatefulWidget {
  const MilkRouteHomePage({super.key});

  @override
  State<MilkRouteHomePage> createState() => _MilkRouteHomePageState();
}

class _MilkRouteHomePageState extends State<MilkRouteHomePage> {
  int _navIndex = 0;
  DateTime _selectedDate = DateTime.now();
  DateTime _calendarMonth = DateTime(DateTime.now().year, DateTime.now().month);
  String _timetableFilter = 'all';

  bool _ownerSignedIn = false;
  bool _isNewUserLogMode = false;
  bool _obscurePassword = true;
  bool _rememberOwnerId = true;
  bool _agreeNewUserPolicy = true;
  String _ownerLoginId = 'GAUT_01';
  String? _authError;

  Map<String, String> _registeredUsers = {'GAUT_01': 'milk123'};

  final TextEditingController _loginUserIdCtrl =
      TextEditingController(text: 'GAUT_01');
  final TextEditingController _loginPasswordCtrl = TextEditingController();
  final TextEditingController _newUserIdCtrl = TextEditingController();
  final TextEditingController _newUserPassCtrl = TextEditingController();
  final TextEditingController _confirmNewUserPassCtrl = TextEditingController();
  final TextEditingController _commandCtrl = TextEditingController();
  final TextEditingController _logSearchCtrl = TextEditingController();
  final TextEditingController _houseSearchCtrl = TextEditingController();

  List<HouseCustomer> _houses = [];
  Map<String, Map<String, DayHouseRecord>> _recordsByDate = {};
  List<ActivityLogEntry> _activityLogs = [];
  Map<String, String> _tomorrowVoiceMarks = {};

  String _logCategoryFilter = 'all';
  String _logSearchQuery = '';
  String _houseSearchQuery = '';

  late final stt.SpeechToText _speech;
  late final FlutterTts _tts;
  bool _ttsReady = false;
  bool _speechAvailable = false;
  bool _isListening = false;
  String _selectedVoiceLang = 'en_IN';
  String? _activeLocaleId = 'en_IN';

  bool _isSaving = false;
  bool _pendingSave = false;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _tts = FlutterTts();
    _initTts();
    _initAll();
  }

  Future<void> _initTts() async {
    try {
      await _tts.setSpeechRate(0.46);
      await _tts.setPitch(0.95);
      await _tts.awaitSpeakCompletion(true);
      _ttsReady = true;
    } catch (_) {
      _ttsReady = false;
    }
  }

  Future<String> _resolveBestLocale(
    String voiceLang, {
    bool forTts = false,
  }) async {
    final candidates = _localeCandidatesByVoiceLang[voiceLang] ?? [voiceLang];
    try {
      if (forTts) {
        final rawVoices = await _tts.getVoices;
        if (rawVoices is List) {
          for (final cand in candidates) {
            final norm = cand.replaceAll('_', '-').toLowerCase();
            final prefix = norm.split('-').first;
            for (final v in rawVoices) {
              if (v is! Map) continue;
              final loc = (v['locale']?.toString() ?? '')
                  .replaceAll('_', '-')
                  .toLowerCase();
              if (loc == norm || loc.startsWith('$prefix-')) {
                return v['locale']!.toString();
              }
            }
          }
        }
      } else {
        final locales = await _speech.locales();
        for (final cand in candidates) {
          final norm = cand.replaceAll('-', '_').toLowerCase();
          final prefix = norm.split('_').first;
          for (final loc in locales) {
            final idNorm = loc.localeId.replaceAll('-', '_').toLowerCase();
            if (idNorm == norm || idNorm.startsWith('${prefix}_')) {
              return loc.localeId;
            }
          }
        }
      }
    } catch (_) {}
    return forTts ? candidates.first.replaceAll('_', '-') : candidates.first;
  }

  Future<void> _applyVoiceGenderForLang(String voiceLang) async {
    final isEnglishMale = voiceLang == 'en_IN';
    final resolvedLocale = await _resolveBestLocale(voiceLang, forTts: true);
    await _tts.setLanguage(resolvedLocale);
    await _tts.setPitch(isEnglishMale ? 0.92 : 1.12);
    await _tts.setSpeechRate(0.46);

    try {
      final rawVoices = await _tts.getVoices;
      if (rawVoices is List) {
        final targetNorm = resolvedLocale.replaceAll('_', '-').toLowerCase();
        final langPrefix = targetNorm.split('-').first;
        Map<String, String>? genderMatch;
        Map<String, String>? anyLocaleMatch;

        for (final v in rawVoices) {
          if (v is! Map) continue;
          final map = v.map((k, val) => MapEntry(k.toString(), val.toString()));
          final vLocale =
              (map['locale'] ?? '').replaceAll('_', '-').toLowerCase();
          final vName = (map['name'] ?? '').toLowerCase();
          final vGender = (map['gender'] ?? '').toLowerCase();

          if (vLocale == targetNorm ||
              vLocale.startsWith('$langPrefix-') ||
              vLocale == langPrefix) {
            anyLocaleMatch ??= map;
            if (isEnglishMale) {
              if (vGender == 'male' ||
                  (!vName.contains('female') &&
                      (vName.contains('male') ||
                          vName.contains('man') ||
                          vName.contains('m0') ||
                          vName.contains('rishi') ||
                          vName.contains('prabhat') ||
                          vName.contains('daniel') ||
                          vName.contains('david') ||
                          vName.contains('en-in-x-end') ||
                          vName.contains('en-in-x-ene') ||
                          vName.contains('en-us-x-iom') ||
                          vName.contains('en-us-x-tpd')))) {
                genderMatch = map;
                break;
              }
            } else {
              if (vGender == 'female' ||
                  vName.contains('female') ||
                  vName.contains('woman') ||
                  vName.contains('f0') ||
                  vName.contains('sangeeta') ||
                  vName.contains('kavya') ||
                  vName.contains('veena') ||
                  vName.contains('shruti') ||
                  vName.contains('pallavi') ||
                  vName.contains('smita') ||
                  vName.contains('ta-in-x-')) {
                genderMatch = map;
                break;
              }
            }
          }
        }

        final chosen = genderMatch ?? anyLocaleMatch;
        if (chosen != null &&
            (chosen['name'] ?? '').isNotEmpty &&
            (chosen['locale'] ?? '').isNotEmpty) {
          await _tts.setVoice({
            'name': chosen['name']!,
            'locale': chosen['locale']!,
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _speakConfirmationInSelectedLanguage(
    String spokenText, {
    String? voiceLang,
  }) async {
    if (spokenText.trim().isEmpty) return;
    final langKey = voiceLang ?? _selectedVoiceLang;
    try {
      if (!_ttsReady) {
        await _initTts();
      }
      await _tts.stop();
      await _applyVoiceGenderForLang(langKey);
      await _tts.speak(spokenText);
    } catch (_) {}
  }

  @override
  void dispose() {
    _tts.stop();
    _loginUserIdCtrl.dispose();
    _loginPasswordCtrl.dispose();
    _newUserIdCtrl.dispose();
    _newUserPassCtrl.dispose();
    _confirmNewUserPassCtrl.dispose();
    _commandCtrl.dispose();
    _logSearchCtrl.dispose();
    _houseSearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _initAll() async {
    await _loadSavedData();
    await _ensureMicReady();
  }

  Color _dotColorForHouse(HouseCustomer h) {
    final idx = _houses.indexWhere((item) => item.id == h.id);
    final safeIdx = idx >= 0 ? idx : h.id.hashCode.abs();
    return _personDotPalette[safeIdx % _personDotPalette.length];
  }

  String _dateKey(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  HouseCustomer? _findHouseById(String? id) {
    if (id == null) return null;
    for (final h in _houses) {
      if (h.id == id) return h;
    }
    return null;
  }

  bool _isGenericMapsHome(String value) {
    final v = value.trim().toLowerCase();
    return v.isEmpty ||
        v == 'https://www.google.com/maps' ||
        v == 'http://www.google.com/maps' ||
        v == 'https://www.google.com/maps/' ||
        v == 'https://maps.google.com';
  }

  String _resolveIndividualLocationUrl({
    required String savedMapLink,
    required String routeAddress,
    String? doorNo,
    String? customerName,
  }) {
    final mapTrimmed = savedMapLink.trim();
    if (!_isGenericMapsHome(mapTrimmed)) {
      if (mapTrimmed.startsWith('http://') ||
          mapTrimmed.startsWith('https://')) {
        return mapTrimmed;
      }
      return 'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(mapTrimmed)}';
    }

    final addrTrimmed = routeAddress.trim();
    if (addrTrimmed.isNotEmpty) {
      if (addrTrimmed.startsWith('http://') ||
          addrTrimmed.startsWith('https://')) {
        return addrTrimmed;
      }
      return 'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(addrTrimmed)}';
    }

    final fallbackParts = [
      if (doorNo != null && doorNo.trim().isNotEmpty) 'Door ${doorNo.trim()}',
      if (customerName != null && customerName.trim().isNotEmpty)
        customerName.trim(),
    ];
    if (fallbackParts.isNotEmpty) {
      return 'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(fallbackParts.join(', '))}';
    }

    return 'https://www.google.com/maps';
  }

  String _googleMapsUrlForHouse(
    HouseCustomer house, {
    String? overrideMapLink,
    String? overrideAddress,
  }) {
    return _resolveIndividualLocationUrl(
      savedMapLink: overrideMapLink ?? house.googleMapUrl,
      routeAddress: overrideAddress ?? house.routeAddress,
      doorNo: house.doorNo,
      customerName: house.name,
    );
  }

  Future<void> _launchMapsUrl(String mapUrl) async {
    final baseLink =
        mapUrl.trim().isNotEmpty ? mapUrl.trim() : 'https://www.google.com/maps';
    final uri = Uri.parse(baseLink);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _openRouteInGoogleMap(
    HouseCustomer house, {
    String? overrideMapLink,
    String? overrideAddress,
  }) async {
    final mapUrl = _googleMapsUrlForHouse(
      house,
      overrideMapLink: overrideMapLink,
      overrideAddress: overrideAddress,
    );
    await _launchMapsUrl(mapUrl);
  }

  Future<void> _loadSavedData() async {
    final prefs = await SharedPreferences.getInstance();

    final savedOwnerId = prefs.getString(_ownerIdKey);
    final savedSession = prefs.getBool(_ownerSessionKey);
    final savedUsersRaw = prefs.getString(_usersMapKey);
    final savedLang = prefs.getString(_voiceLangKey);
    final savedMarksRaw = prefs.getString(_tomorrowVoiceMarksKey);

    if (savedLang != null && _voiceLangLabels.containsKey(savedLang)) {
      _selectedVoiceLang = savedLang;
      _activeLocaleId = savedLang;
    }

    if (savedMarksRaw != null && savedMarksRaw.isNotEmpty) {
      final decodedMarks = Map<String, dynamic>.from(jsonDecode(savedMarksRaw));
      _tomorrowVoiceMarks =
          decodedMarks.map((k, v) => MapEntry(k, v.toString()));
    }

    if (savedUsersRaw != null && savedUsersRaw.isNotEmpty) {
      final decoded = Map<String, dynamic>.from(jsonDecode(savedUsersRaw));
      _registeredUsers = decoded.map(
        (k, v) => MapEntry(k.toUpperCase(), v.toString()),
      );
    }
    _registeredUsers.putIfAbsent('GAUT_01', () => 'milk123');

    if (savedOwnerId != null && savedOwnerId.trim().isNotEmpty) {
      _ownerLoginId = savedOwnerId.trim().toUpperCase();
      _loginUserIdCtrl.text = _ownerLoginId;
    }

    final housesRaw = prefs.getString(_housesKey);
    if (housesRaw != null && housesRaw.isNotEmpty) {
      final list = jsonDecode(housesRaw) as List<dynamic>;
      _houses = list
          .map((e) => HouseCustomer.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } else {
      _houses = [];
    }

    final recordsRaw = prefs.getString(_recordsKey);
    if (recordsRaw != null && recordsRaw.isNotEmpty) {
      final outer = Map<String, dynamic>.from(jsonDecode(recordsRaw));
      _recordsByDate = outer.map((dateStr, innerVal) {
        final inner = Map<String, dynamic>.from(innerVal as Map);
        return MapEntry(
          dateStr,
          inner.map(
            (houseId, recVal) => MapEntry(
              houseId,
              DayHouseRecord.fromJson(Map<String, dynamic>.from(recVal as Map)),
            ),
          ),
        );
      });
    } else {
      _recordsByDate = {};
    }

    final logsRaw = prefs.getString(_activityLogKey);
    if (logsRaw != null && logsRaw.isNotEmpty) {
      final list = jsonDecode(logsRaw) as List<dynamic>;
      _activityLogs = list
          .map((e) => ActivityLogEntry.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } else {
      _activityLogs = [];
    }

    if (!mounted) return;
    setState(() {
      _ownerSignedIn = savedSession ?? false;
    });
  }

  Future<void> _resetAllFreshData() async {
    setState(() {
      _houses = [];
      _recordsByDate = {};
      _activityLogs = [];
      _tomorrowVoiceMarks = {};
    });
    await _persistAll();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('All houses & entries cleared. Ready for fresh entry.'),
      ),
    );
  }

  Future<void> _persistAll() async {
    if (_isSaving) {
      _pendingSave = true;
      return;
    }
    _isSaving = true;
    try {
      do {
        _pendingSave = false;
        final prefs = await SharedPreferences.getInstance();
        if (_rememberOwnerId) {
          await prefs.setString(_ownerIdKey, _ownerLoginId);
        } else {
          await prefs.setString(_ownerIdKey, 'GAUT_01');
        }
        await prefs.setBool(_ownerSessionKey, _ownerSignedIn);
        await prefs.setString(_voiceLangKey, _selectedVoiceLang);
        await prefs.setString(
            _tomorrowVoiceMarksKey, jsonEncode(_tomorrowVoiceMarks));
        await prefs.setString(_usersMapKey, jsonEncode(_registeredUsers));
        await prefs.setString(
          _housesKey,
          jsonEncode(_houses.map((e) => e.toJson()).toList()),
        );
        final encodedRecords = _recordsByDate.map(
          (dateStr, inner) => MapEntry(
            dateStr,
            inner.map((houseId, rec) => MapEntry(houseId, rec.toJson())),
          ),
        );
        await prefs.setString(_recordsKey, jsonEncode(encodedRecords));
        await prefs.setString(
          _activityLogKey,
          jsonEncode(_activityLogs.map((e) => e.toJson()).toList()),
        );
      } while (_pendingSave);
    } finally {
      _isSaving = false;
    }
  }

  Future<void> _recordActivity({
    required String category,
    required String badgeText,
    required String title,
    required String subtitle,
    String? houseId,
    Map<String, Map<String, dynamic>>? undoSnapshot,
  }) async {
    final entry = ActivityLogEntry(
      id: 'log_${DateTime.now().millisecondsSinceEpoch}',
      timestamp: DateTime.now(),
      category: category,
      badgeText: badgeText,
      title: title,
      subtitle: subtitle,
      houseId: houseId,
      ownerId: _ownerLoginId,
      undoSnapshot: undoSnapshot,
    );
    setState(() {
      _activityLogs.insert(0, entry);
      if (_activityLogs.length > 300) {
        _activityLogs = _activityLogs.sublist(0, 300);
      }
    });
    await _persistAll();
  }

  Future<void> _handleOwnerSignIn() async {
    final id = _loginUserIdCtrl.text.trim().toUpperCase();
    final pass = _loginPasswordCtrl.text;

    if (id.isEmpty || pass.isEmpty) {
      setState(() => _authError = 'Please enter both User ID and Password.');
      return;
    }

    final expectedPass = _registeredUsers[id];
    if (expectedPass == null || expectedPass != pass) {
      setState(() => _authError = 'Invalid User ID or Password.');
      return;
    }

    setState(() {
      _ownerLoginId = id;
      _ownerSignedIn = true;
      _authError = null;
      _loginPasswordCtrl.clear();
    });

    await _recordActivity(
      category: 'owner',
      badgeText: 'OWNER LOGIN',
      title: 'Signed in as $id',
      subtitle: 'Authorized session started',
    );
  }

  Future<void> _handleRegisterNewUserLog() async {
    final newId = _newUserIdCtrl.text.trim().toUpperCase();
    final pass = _newUserPassCtrl.text;
    final confirm = _confirmNewUserPassCtrl.text;

    if (newId.isEmpty || pass.isEmpty) {
      setState(() => _authError = 'Enter a New User ID and Password.');
      return;
    }
    if (pass.length < 4) {
      setState(() => _authError = 'Password must be at least 4 characters.');
      return;
    }
    if (pass != confirm) {
      setState(() => _authError = 'Passwords do not match.');
      return;
    }
    if (!_agreeNewUserPolicy) {
      setState(
          () => _authError = 'Please agree to Terms of Use & Access Policy.');
      return;
    }
    if (_registeredUsers.containsKey(newId)) {
      setState(() => _authError = 'User ID "$newId" already exists.');
      return;
    }

    _registeredUsers[newId] = pass;

    setState(() {
      _ownerLoginId = newId;
      _loginUserIdCtrl.text = newId;
      _ownerSignedIn = true;
      _isNewUserLogMode = false;
      _authError = null;
      _newUserIdCtrl.clear();
      _newUserPassCtrl.clear();
      _confirmNewUserPassCtrl.clear();
    });

    await _recordActivity(
      category: 'owner',
      badgeText: 'NEW USER LOG',
      title: 'Created & signed in as $newId',
      subtitle: 'New user log credentials registered',
    );
  }

  Future<void> _signOutOwnerSession() async {
    await _recordActivity(
      category: 'owner',
      badgeText: 'SIGN OUT',
      title: 'Signed out from $_ownerLoginId',
      subtitle: 'Session locked',
    );
    if (!mounted) return;
    setState(() {
      _ownerSignedIn = false;
      _isNewUserLogMode = false;
      _authError = null;
    });
    await _persistAll();
  }

  Future<void> _openChangePasswordDialog() async {
    final newPassCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _milkCard,
        title: Text('Update Password ($_ownerLoginId)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: newPassCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'New Password'),
            ),
            TextField(
              controller: confirmCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Confirm Password'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _emerald),
            onPressed: () async {
              final p1 = newPassCtrl.text;
              final p2 = confirmCtrl.text;
              if (p1.length < 4 || p1 != p2) return;
              _registeredUsers[_ownerLoginId] = p1;
              await _recordActivity(
                category: 'owner',
                badgeText: 'PASSWORD UPDATED',
                title: 'Password updated for $_ownerLoginId',
                subtitle: 'Owner credentials updated',
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save Password'),
          ),
        ],
      ),
    );
  }

  Future<void> _openOwnerAccountDialog() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _milkCard,
        title: const Text('Owner Session & Users'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Active Login ID: $_ownerLoginId',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Registered User IDs: ${_registeredUsers.keys.join(', ')}',
              style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFB91C1C),
                side: const BorderSide(color: Color(0xFFFCA5A5)),
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                await _resetAllFreshData();
              },
              icon: const Icon(Icons.delete_sweep_outlined, size: 16),
              label: const Text('Clear All Houses & Logs (Fresh Start)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _openChangePasswordDialog();
            },
            child: const Text('Change Password'),
          ),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _ownerSignedIn = false;
                _isNewUserLogMode = true;
                _authError = null;
              });
            },
            icon: const Icon(Icons.person_add_outlined, size: 16),
            label: const Text('New User Log'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: _emerald),
            onPressed: () async {
              Navigator.pop(ctx);
              await _signOutOwnerSession();
            },
            icon: const Icon(Icons.logout, size: 16),
            label: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }

  DayHouseRecord _buildRecordForPreset(
    HouseCustomer h,
    PlanPreset preset,
  ) {
    double mL = h.defaultMorningL;
    double eL = h.defaultEveningL;
    double nL = h.defaultNightL;

    switch (preset) {
      case PlanPreset.defaultPlan:
        break;
      case PlanPreset.extraHalfL:
        mL = mL > 0 ? mL + 0.5 : 1.5;
        break;
      case PlanPreset.extraOneL:
        mL = mL > 0 ? mL + 1.0 : 2.0;
        break;
      case PlanPreset.lessHalfL:
        mL = 0.5;
        eL = 0.0;
        nL = 0.0;
        break;
      case PlanPreset.extraTwoL:
        mL = 2.0;
        eL = 0.0;
        nL = 0.0;
        break;
      case PlanPreset.morningOnly:
        mL = mL > 0 ? mL : 1.0;
        eL = 0.0;
        nL = 0.0;
        break;
      case PlanPreset.eveningOnly:
        mL = 0.0;
        eL = eL > 0 ? eL : 1.0;
        nL = 0.0;
        break;
      case PlanPreset.nightOnly:
        mL = 0.0;
        eL = 0.0;
        nL = nL > 0 ? nL : 1.0;
        break;
      case PlanPreset.noMilk:
        return DayHouseRecord(
          morning: SlotEntry(
              status: SlotStatus.noMilk, liters: 0.0, updatedBy: _ownerLoginId),
          evening: SlotEntry(
              status: SlotStatus.noMilk, liters: 0.0, updatedBy: _ownerLoginId),
          night: SlotEntry(
              status: SlotStatus.noMilk, liters: 0.0, updatedBy: _ownerLoginId),
        );
    }

    return DayHouseRecord(
      morning: mL > 0
          ? SlotEntry(
              status: SlotStatus.pending, liters: mL, updatedBy: _ownerLoginId)
          : const SlotEntry(),
      evening: eL > 0
          ? SlotEntry(
              status: SlotStatus.pending, liters: eL, updatedBy: _ownerLoginId)
          : const SlotEntry(),
      night: nL > 0
          ? SlotEntry(
              status: SlotStatus.pending, liters: nL, updatedBy: _ownerLoginId)
          : const SlotEntry(),
    );
  }

  String _presetLabel(PlanPreset preset) {
    switch (preset) {
      case PlanPreset.defaultPlan:
        return 'Default Plan';
      case PlanPreset.noMilk:
        return 'No Milk';
      case PlanPreset.morningOnly:
        return 'Morning Only';
      case PlanPreset.eveningOnly:
        return 'Evening Only';
      case PlanPreset.nightOnly:
        return 'Night Only';
      case PlanPreset.extraHalfL:
        return '+0.5L Extra';
      case PlanPreset.extraOneL:
        return '+1L Extra';
      case PlanPreset.lessHalfL:
        return 'Less <1L (0.5L)';
      case PlanPreset.extraTwoL:
        return 'Extra Milk (2L)';
    }
  }

  bool _isExtraOrModifiedRecord(HouseCustomer h, DayHouseRecord rec) {
    double activeL = 0;
    if (rec.morning.status == SlotStatus.pending ||
        rec.morning.status == SlotStatus.delivered) {
      activeL += rec.morning.liters;
    }
    if (rec.evening.status == SlotStatus.pending ||
        rec.evening.status == SlotStatus.delivered) {
      activeL += rec.evening.liters;
    }
    if (rec.night.status == SlotStatus.pending ||
        rec.night.status == SlotStatus.delivered) {
      activeL += rec.night.liters;
    }
    final baseL = h.defaultMorningL + h.defaultEveningL + h.defaultNightL;
    return activeL > baseL + 0.01;
  }

  bool _isLeaveOrNoMilkRecord(DayHouseRecord rec) {
    return rec.morning.status == SlotStatus.noMilk ||
        rec.evening.status == SlotStatus.noMilk ||
        rec.night.status == SlotStatus.noMilk;
  }

  bool _isMissedRecord(DayHouseRecord rec) {
    return rec.morning.status == SlotStatus.missed ||
        rec.evening.status == SlotStatus.missed ||
        rec.night.status == SlotStatus.missed;
  }

  List<String> _dayNoticesForDate(DateTime date) {
    final notices = <String>[];
    final k = _dateKey(date);
    final tmrwKey =
        _dateKey(_dateOnly(DateTime.now()).add(const Duration(days: 1)));

    if (k == tmrwKey && _tomorrowVoiceMarks.containsKey(k)) {
      notices.add('Tomorrow Voice Mark: ${_tomorrowVoiceMarks[k]}');
    }

    for (final h in _houses) {
      final rec = _effectiveRecordFor(h, date);
      final plan = h.activePlan;
      final dOnly = _dateOnly(date);
      final inCustomRange = plan != null &&
          !dOnly.isBefore(_dateOnly(plan.fromDate)) &&
          !dOnly.isAfter(_dateOnly(plan.toDate));

      if (_isLeaveOrNoMilkRecord(rec)) {
        notices.add(
            'Leave / No Milk: Door ${h.doorNo} (${h.name})${inCustomRange ? " · ${plan.label}" : ""}');
      } else if (_isMissedRecord(rec)) {
        notices.add('Missed: Door ${h.doorNo} (${h.name})');
      } else if (_isExtraOrModifiedRecord(h, rec) || inCustomRange) {
        final totL = (rec.morning.status == SlotStatus.pending ||
                    rec.morning.status == SlotStatus.delivered
                ? rec.morning.liters
                : 0.0) +
            (rec.evening.status == SlotStatus.pending ||
                    rec.evening.status == SlotStatus.delivered
                ? rec.evening.liters
                : 0.0) +
            (rec.night.status == SlotStatus.pending ||
                    rec.night.status == SlotStatus.delivered
                ? rec.night.liters
                : 0.0);
        notices.add(
            'Extra / Plan (${_fmtL(totL)}L): Door ${h.doorNo} (${h.name})${inCustomRange ? " · ${plan.label}" : ""}');
      }
    }
    return notices;
  }

  Future<void> _applyPersonCustomPlan({
    required HouseCustomer house,
    required PlanPreset preset,
    required DateTime fromDate,
    required DateTime toDate,
  }) async {
    final start = _dateOnly(fromDate);
    final end = toDate.isBefore(start) ? start : _dateOnly(toDate);
    final totalDays = end.difference(start).inDays + 1;
    final undoSnapshot = <String, Map<String, dynamic>>{};

    for (int i = 0; i < totalDays; i++) {
      final d = start.add(Duration(days: i));
      final k = _dateKey(d);
      final prev = _effectiveRecordFor(house, d);
      undoSnapshot[k] = {house.id: prev.toJson()};

      final nextRec = _buildRecordForPreset(house, preset);
      _recordsByDate.putIfAbsent(k, () => {});
      _recordsByDate[k]![house.id] = nextRec;
    }

    final planObj = preset == PlanPreset.defaultPlan
        ? null
        : CustomSchedulePlan(
            preset: preset,
            fromDate: start,
            toDate: end,
            label: _presetLabel(preset),
          );

    setState(() {
      final idx = _houses.indexWhere((h) => h.id == house.id);
      if (idx != -1) {
        _houses[idx] = _houses[idx].copyWith(
          activePlan: planObj,
          clearPlan: planObj == null,
        );
      }
    });

    await _recordActivity(
      category: 'future',
      badgeText: 'FUTURE PLAN',
      title:
          '${house.code} · Door ${house.doorNo} (${house.name}) → ${_presetLabel(preset)}',
      subtitle:
          'From ${_formatShortDate(start)} to ${_formatShortDate(end)} ($totalDays ${totalDays == 1 ? 'Day' : 'Days'})',
      houseId: house.id,
      undoSnapshot: undoSnapshot,
    );
  }

  DayHouseRecord _effectiveRecordFor(HouseCustomer h, DateTime date) {
    final key = _dateKey(date);
    final stored = _recordsByDate[key]?[h.id];
    if (stored != null) return stored;

    final plan = h.activePlan;
    final dOnly = _dateOnly(date);
    if (plan != null &&
        !dOnly.isBefore(_dateOnly(plan.fromDate)) &&
        !dOnly.isAfter(_dateOnly(plan.toDate))) {
      return _buildRecordForPreset(h, plan.preset);
    }

    return DayHouseRecord(
      morning: h.defaultMorningL > 0
          ? SlotEntry(
              status: SlotStatus.pending,
              liters: h.defaultMorningL,
              updatedBy: _ownerLoginId,
            )
          : const SlotEntry(),
      evening: h.defaultEveningL > 0
          ? SlotEntry(
              status: SlotStatus.pending,
              liters: h.defaultEveningL,
              updatedBy: _ownerLoginId,
            )
          : const SlotEntry(),
      night: h.defaultNightL > 0
          ? SlotEntry(
              status: SlotStatus.pending,
              liters: h.defaultNightL,
              updatedBy: _ownerLoginId,
            )
          : const SlotEntry(),
    );
  }

  Future<void> _cycleSlotOnSelectedDate(
      HouseCustomer house, SlotType slot) async {
    final key = _dateKey(_selectedDate);
    final currentRec = _effectiveRecordFor(house, _selectedDate);

    final snapshot = <String, Map<String, dynamic>>{
      key: {house.id: currentRec.toJson()},
    };

    SlotEntry currentSlot;
    double defaultL;
    switch (slot) {
      case SlotType.morning:
        currentSlot = currentRec.morning;
        defaultL = house.defaultMorningL > 0 ? house.defaultMorningL : 1.0;
        break;
      case SlotType.evening:
        currentSlot = currentRec.evening;
        defaultL = house.defaultEveningL > 0 ? house.defaultEveningL : 1.0;
        break;
      case SlotType.night:
        currentSlot = currentRec.night;
        defaultL = house.defaultNightL > 0 ? house.defaultNightL : 1.0;
        break;
    }

    final liters = currentSlot.liters > 0 ? currentSlot.liters : defaultL;
    SlotEntry nextSlot;
    switch (currentSlot.status) {
      case SlotStatus.none:
        nextSlot = SlotEntry(
          status: SlotStatus.pending,
          liters: liters,
          updatedBy: _ownerLoginId,
        );
        break;
      case SlotStatus.pending:
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Delivery requires customer token verification in the Staff dashboard.')),
          );
        }
        return;
      case SlotStatus.delivered:
        nextSlot = SlotEntry(
          status: SlotStatus.noMilk,
          liters: 0.0,
          updatedBy: _ownerLoginId,
        );
        break;
      case SlotStatus.noMilk:
        nextSlot = SlotEntry(
          status: SlotStatus.missed,
          liters: liters,
          updatedBy: _ownerLoginId,
        );
        break;
      case SlotStatus.missed:
        nextSlot = SlotEntry(
          status: SlotStatus.pending,
          liters: defaultL,
          updatedBy: _ownerLoginId,
        );
        break;
    }

    final updatedRec = currentRec.copyWith(
      morning: slot == SlotType.morning ? nextSlot : null,
      evening: slot == SlotType.evening ? nextSlot : null,
      night: slot == SlotType.night ? nextSlot : null,
    );

    setState(() {
      _recordsByDate.putIfAbsent(key, () => {});
      _recordsByDate[key]![house.id] = updatedRec;
    });

    final isDelivered = nextSlot.status == SlotStatus.delivered;
    final val = nextSlot.liters * house.ratePerLiter;
    await _recordActivity(
      category: isDelivered ? 'delivery' : 'status',
      badgeText: isDelivered ? 'DELIVERED' : 'STATUS CHANGE',
      title: isDelivered
          ? '${_slotLabel(slot)} ${_fmtL(nextSlot.liters)}L delivered · Rate ₹${house.ratePerLiter.toStringAsFixed(0)}/L · Value ₹${val.toStringAsFixed(0)}'
          : '${_slotLabel(slot)} marked: ${_statusLabel(nextSlot.status)}',
      subtitle:
          '${house.code} · ${house.doorNo} — ${house.name} (${_formatShortDate(_selectedDate)})',
      houseId: house.id,
      undoSnapshot: snapshot,
    );
  }

  String _normalizeSpokenNumbers(String input) {
    final map = <String, String>{
      'zero': '0',
      'half': '0.5',
      'one': '1',
      'two': '2',
      'three': '3',
      'four': '4',
      'five': '5',
      'six': '6',
      'seven': '7',
      'eight': '8',
      'nine': '9',
      'ten': '10',
      'fifteen': '15',
      'thirty': '30',
      'அரை': '0.5',
      'ஒன்று': '1',
      'ஒரு': '1',
      'இரண்டு': '2',
      'ரெண்டு': '2',
      'மூன்று': '3',
      'நான்கு': '4',
      'ஐந்து': '5',
      'ஆறு': '6',
      'ஏழு': '7',
      'எட்டு': '8',
      'ஒன்பது': '9',
      'பத்து': '10',
      'டெலிவரி': 'delivered',
      'வழங்கப்பட்டது': 'delivered',
      'கூடுதல்': 'add',
      'சேர்': 'add',
      'சேர்க்கவும்': 'add',
      'நாளை மறுநாள்': 'day after',
      'நாளை': 'tomorrow',
      'இன்று': 'today',
      'பால் வேண்டாம்': 'no milk',
      'வேண்டாம்': 'no milk',
      'காலை மட்டும்': 'morning only',
      'மாலை மட்டும்': 'evening only',
      'இரவு மட்டும்': 'night only',
      'காலை': 'morning',
      'மாலை': 'evening',
      'இரவு': 'night',
      'நாட்கள்': 'days',
      'நாள்': 'days',
      'லிட்டர்': 'liter',
      'கதவு': 'door',
      'అర': '0.5',
      'ఒకటి': '1',
      'ఒక': '1',
      'రెండు': '2',
      'మూడు': '3',
      'నాలుగు': '4',
      'ఐదు': '5',
      'ఆరు': '6',
      'ఏడు': '7',
      'ఎనిమిది': '8',
      'తొమ్మిది': '9',
      'పది': '10',
      'అదనంగా': 'add',
      'కలుపు': 'add',
      'కలపండి': 'add',
      'ఎల్లుండి': 'day after',
      'రేపు': 'tomorrow',
      'ఈరోజు': 'today',
      'పాలు వద్దు': 'no milk',
      'వద్దు': 'no milk',
      'ఉదయం మాత్రమే': 'morning only',
      'సాయంత్రం మాత్రమే': 'evening only',
      'రాత్రి మాత్రమే': 'night only',
      'ఉదయం': 'morning',
      'సాయంత్రం': 'evening',
      'రాత్రి': 'night',
      'రోజులు': 'days',
      'రోజు': 'days',
      'లీటర్': 'liter',
      'డోర్': 'door',
    };
    var out = input.toLowerCase();
    map.forEach((word, replacement) {
      out = out.replaceAll(word, ' $replacement ');
    });
    return out.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  Future<bool> _ensureMicReady({bool forceReinit = false}) async {
    if (_speechAvailable && !forceReinit) {
      _activeLocaleId = await _resolveBestLocale(_selectedVoiceLang,
          forTts: false);
      return true;
    }

    try {
      final ok = await _speech.initialize(
        onStatus: (status) {
          if (!mounted) return;
          setState(() {
            if (status == 'listening') {
              _isListening = true;
            } else if (status == 'done' || status == 'notListening') {
              _isListening = false;
            }
          });
        },
        onError: (_) {
          if (!mounted) return;
          setState(() {
            _isListening = false;
          });
        },
      );

      String localeId = _selectedVoiceLang;
      if (ok) {
        localeId = await _resolveBestLocale(_selectedVoiceLang, forTts: false);
      }

      if (mounted) {
        setState(() {
          _speechAvailable = ok;
          _activeLocaleId = localeId;
        });
      }
      return ok;
    } catch (_) {
      if (mounted) {
        setState(() {
          _speechAvailable = false;
        });
      }
      return false;
    }
  }

  String _buildConfirmationMessage({
    required String voiceLang,
    required HouseCustomer targetHouse,
    required DateTime startDate,
    required DateTime todayOnly,
    required DateTime tomorrowOnly,
    required int daysCount,
    required bool isNoMilk,
    required bool isAdditive,
    required bool markDelivered,
    required SlotType? targetSlot,
    required double? parsedLiters,
    required double finalSlotL,
  }) {
    final lStr = _fmtL(parsedLiters ?? 1.0);
    final totalStr = _fmtL(finalSlotL);
    final slotWordEn = targetSlot == SlotType.night
        ? 'night'
        : targetSlot == SlotType.evening
            ? 'evening'
            : 'morning';
    final slotWordTa = targetSlot == SlotType.night
        ? 'இரவு'
        : targetSlot == SlotType.evening
            ? 'மாலை'
            : 'காலை';
    final slotWordTe = targetSlot == SlotType.night
        ? 'రాత్రి'
        : targetSlot == SlotType.evening
            ? 'సాయంత్రం'
            : 'ఉదయం';

    if (voiceLang == 'ta_IN') {
      final dayTa = _dateKey(startDate) == _dateKey(tomorrowOnly)
          ? 'நாளை'
          : _dateKey(startDate) == _dateKey(todayOnly)
              ? 'இன்று'
              : _formatShortDate(startDate);
      final actionTa = isNoMilk
          ? 'பால் வேண்டாம் என குறிக்கப்பட்டுள்ளது'
          : markDelivered
              ? '$dayTa $slotWordTa $totalStr லிட்டர் வழங்கப்பட்டது என மாற்றப்பட்டுள்ளது'
              : isAdditive && parsedLiters != null
                  ? '$dayTa $slotWordTa $lStr லிட்டர் சேர்க்கப்பட்டு மொத்தம் $totalStr லிட்டராக உள்ளது'
                  : parsedLiters != null
                      ? '$dayTa $slotWordTa $totalStr லிட்டர் பால் அமைக்கப்பட்டுள்ளது'
                      : '$dayTa பால் திட்டம் புதுப்பிக்கப்பட்டுள்ளது';
      return 'கதவு எண் ${targetHouse.doorNo}, ${targetHouse.name}. $daysCount நாட்களுக்கு $actionTa. உறுதி செய்கிறீர்களா?';
    }

    if (voiceLang == 'te_IN') {
      final dayTe = _dateKey(startDate) == _dateKey(tomorrowOnly)
          ? 'రేపు'
          : _dateKey(startDate) == _dateKey(todayOnly)
              ? 'ఈరోజు'
              : _formatShortDate(startDate);
      final actionTe = isNoMilk
          ? 'పాలు వద్దు అని నమోదు చేయబడింది'
          : markDelivered
              ? '$dayTe $slotWordTe $totalStr లీటర్లు డెలివరీ అయినట్లు మార్చబడింది'
              : isAdditive && parsedLiters != null
                  ? '$dayTe $slotWordTe $lStr లీటర్లు అదనంగా కలిపి మొత్తం $totalStr లీటర్లు ఉంది'
                  : parsedLiters != null
                      ? '$dayTe $slotWordTe $totalStr లీటర్లు సెట్ చేయబడింది'
                      : '$dayTe పాల షెడ్యూల్ నవీకరించబడింది';
      return 'డోర్ నం ${targetHouse.doorNo}, ${targetHouse.name}. $daysCount రోజులకు $actionTe. నిర్ధారిస్తున్నారా?';
    }

    final dayEn = _dateKey(startDate) == _dateKey(tomorrowOnly)
        ? 'tomorrow'
        : _dateKey(startDate) == _dateKey(todayOnly)
            ? 'today'
            : _formatShortDate(startDate);
    final actionEn = isNoMilk
        ? 'marked as No Milk'
        : markDelivered
            ? 'marked $slotWordEn ${totalStr}L as Delivered for $dayEn'
            : isAdditive && parsedLiters != null
                ? 'added ${lStr}L to $slotWordEn for $dayEn (total ${totalStr}L)'
                : parsedLiters != null
                    ? 'set $slotWordEn to ${totalStr}L for $dayEn'
                    : 'updated schedule for $dayEn';
    return 'Door ${targetHouse.doorNo}, ${targetHouse.name}. $actionEn for $daysCount ${daysCount == 1 ? 'day' : 'days'}. Confirm and save?';
  }

  _ParsedVoicePlan? _parseCommandToPlan(String raw,
      {HouseCustomer? overrideHouse}) {
    final original = raw.trim();
    if (original.isEmpty || _houses.isEmpty) return null;

    final lower = _normalizeSpokenNumbers(original);

    HouseCustomer target = overrideHouse ?? _houses.first;
    if (overrideHouse == null) {
      int bestScore = 0;
      for (final h in _houses) {
        int score = 0;
        final doorLow = h.doorNo.toLowerCase().trim();
        final codeNum = h.code.toLowerCase().replaceAll('#', '').trim();
        final nameLow = h.name.toLowerCase().trim();

        if (doorLow.isNotEmpty &&
            RegExp('(^|[^a-z0-9])${RegExp.escape(doorLow)}([^a-z0-9]|\$)')
                .hasMatch(lower)) {
          score += 10;
        }
        if (codeNum.isNotEmpty &&
            RegExp('(^|[^a-z0-9])${RegExp.escape(codeNum)}([^a-z0-9]|\$)')
                .hasMatch(lower)) {
          score += 8;
        }
        if (nameLow.isNotEmpty && lower.contains(nameLow)) {
          score += 6;
        }
        if (score > bestScore) {
          bestScore = score;
          target = h;
        }
      }
    }

    final todayOnly = _dateOnly(DateTime.now());
    final tomorrowOnly = todayOnly.add(const Duration(days: 1));
    DateTime startDate = _dateOnly(_selectedDate);
    if (lower.contains('day after')) {
      startDate = todayOnly.add(const Duration(days: 2));
    } else if (lower.contains('tomorrow')) {
      startDate = tomorrowOnly;
    } else if (lower.contains('today')) {
      startDate = todayOnly;
    }

    int daysCount = 1;
    final daysMatch = RegExp(r'(\d+)\s*days?').firstMatch(lower);
    if (daysMatch != null) {
      daysCount = (int.tryParse(daysMatch.group(1)!) ?? 1).clamp(1, 31);
    }

    double? parsedLiters;
    final literMatch = RegExp(
            r'(\d+(?:\.\d+)?)\s*(?:l|lit(?:re|er)s?|liter|litres|liters)\b')
        .firstMatch(lower);
    if (literMatch != null) {
      parsedLiters = double.tryParse(literMatch.group(1)!);
    } else {
      final anyNumMatch = RegExp(r'(?:^|\s)(\d+(?:\.\d+)?)(?=\s|$)')
          .firstMatch(
              lower.replaceAll(RegExp(r'\b\d+\s*days?\b'), ''));
      if (anyNumMatch != null) {
        final cand = double.tryParse(anyNumMatch.group(1)!);
        if (cand != null && cand > 0 && cand <= 25) {
          parsedLiters = cand;
        }
      }
    }

    final isAdditive = lower.contains('add') ||
        lower.contains('extra') ||
        lower.contains('more') ||
        lower.contains('+');

    final isNoMilk = lower.contains('no milk') ||
        lower.contains('cancel') ||
        lower.contains('stop');

    SlotType? explicitSlot;
    if (lower.contains('night')) {
      explicitSlot = SlotType.night;
    } else if (lower.contains('evening')) {
      explicitSlot = SlotType.evening;
    } else if (lower.contains('morning')) {
      explicitSlot = SlotType.morning;
    }

    // Voice entries update planned quantities only. Delivery completion
    // must be verified by the server using the customer's one-time token.
    final markDelivered = false;

    final effectiveSlot = explicitSlot ?? SlotType.morning;

    final plannedMap = <String, DayHouseRecord>{};
    double sampleFinalSlotL = target.defaultMorningL > 0
        ? target.defaultMorningL
        : (parsedLiters ?? 1.0);

    for (int i = 0; i < daysCount; i++) {
      final d = startDate.add(Duration(days: i));
      final k = _dateKey(d);
      final base = _effectiveRecordFor(target, d);

      DayHouseRecord nextRec;
      if (isNoMilk) {
        nextRec = DayHouseRecord(
          morning: SlotEntry(
              status: SlotStatus.noMilk, liters: 0, updatedBy: _ownerLoginId),
          evening: SlotEntry(
              status: SlotStatus.noMilk, liters: 0, updatedBy: _ownerLoginId),
          night: SlotEntry(
              status: SlotStatus.noMilk, liters: 0, updatedBy: _ownerLoginId),
        );
        sampleFinalSlotL = 0;
      } else {
        final existingSlotEntry = effectiveSlot == SlotType.night
            ? base.night
            : (effectiveSlot == SlotType.evening ? base.evening : base.morning);
        final defaultSlotL = effectiveSlot == SlotType.night
            ? (target.defaultNightL > 0 ? target.defaultNightL : 1.0)
            : (effectiveSlot == SlotType.evening
                ? (target.defaultEveningL > 0 ? target.defaultEveningL : 1.0)
                : (target.defaultMorningL > 0 ? target.defaultMorningL : 1.0));

        final double l;
        if (isAdditive) {
          final addVal = parsedLiters ?? 1.0;
          final baseVal =
              existingSlotEntry.liters > 0 ? existingSlotEntry.liters : 0.0;
          l = baseVal + addVal;
        } else if (parsedLiters != null) {
          l = parsedLiters;
        } else {
          l = existingSlotEntry.liters > 0
              ? existingSlotEntry.liters
              : defaultSlotL;
        }

        final nextStatus =
            markDelivered ? SlotStatus.delivered : SlotStatus.pending;
        final nextEntry = SlotEntry(
          status: nextStatus,
          liters: l,
          updatedBy: _ownerLoginId,
        );

        nextRec = base.copyWith(
          morning: effectiveSlot == SlotType.morning ? nextEntry : null,
          evening: effectiveSlot == SlotType.evening ? nextEntry : null,
          night: effectiveSlot == SlotType.night ? nextEntry : null,
        );
        sampleFinalSlotL = l;
      }
      plannedMap[k] = nextRec;
    }

    final endDate = startDate.add(Duration(days: daysCount - 1));
    final resumeDate = startDate.add(Duration(days: daysCount));
    final slotLabel = _slotLabel(effectiveSlot);

    final actionSummary = isNoMilk
        ? 'No Milk (Stop Delivery)'
        : markDelivered
            ? '$slotLabel ${_fmtL(sampleFinalSlotL)}L → Delivered'
            : isAdditive && parsedLiters != null
                ? '$slotLabel +${_fmtL(parsedLiters)}L (Total ${_fmtL(sampleFinalSlotL)}L)'
                : parsedLiters != null
                    ? '$slotLabel ${_fmtL(sampleFinalSlotL)}L'
                    : 'Update $slotLabel Schedule';

    final spokenConfirmation = _buildConfirmationMessage(
      voiceLang: _selectedVoiceLang,
      targetHouse: target,
      startDate: startDate,
      todayOnly: todayOnly,
      tomorrowOnly: tomorrowOnly,
      daysCount: daysCount,
      isNoMilk: isNoMilk,
      isAdditive: isAdditive,
      markDelivered: markDelivered,
      targetSlot: explicitSlot ?? (parsedLiters != null ? SlotType.morning : null),
      parsedLiters: parsedLiters,
      finalSlotL: sampleFinalSlotL,
    );

    return _ParsedVoicePlan(
      originalCommand: original,
      targetHouse: target,
      startDate: startDate,
      endDate: endDate,
      resumeDate: resumeDate,
      daysCount: daysCount,
      actionSummary: actionSummary,
      spokenConfirmation: spokenConfirmation,
      isNoMilk: isNoMilk,
      isAdditive: isAdditive,
      markDelivered: markDelivered,
      targetSlot: explicitSlot,
      parsedLiters: parsedLiters,
      plannedRecordsByDateKey: plannedMap,
    );
  }

  Future<void> _commitParsedVoicePlan(_ParsedVoicePlan plan) async {
    final undoSnapshot = <String, Map<String, dynamic>>{};
    final tomorrowOnly = _dateOnly(DateTime.now()).add(const Duration(days: 1));

    plan.plannedRecordsByDateKey.forEach((dateKey, nextRec) {
      final parsedDate = DateTime.tryParse(dateKey) ?? plan.startDate;
      final prev = _effectiveRecordFor(plan.targetHouse, parsedDate);
      undoSnapshot[dateKey] = {plan.targetHouse.id: prev.toJson()};
      _recordsByDate.putIfAbsent(dateKey, () => {});
      _recordsByDate[dateKey]![plan.targetHouse.id] = nextRec;
    });

    setState(() {
      _selectedDate = plan.startDate;
      _calendarMonth = DateTime(plan.startDate.year, plan.startDate.month);
      _navIndex = 0;
      if (_dateKey(plan.startDate) == _dateKey(tomorrowOnly) ||
          _dateKey(plan.endDate) == _dateKey(tomorrowOnly)) {
        _tomorrowVoiceMarks[_dateKey(tomorrowOnly)] =
            'Door ${plan.targetHouse.doorNo} (${plan.targetHouse.name}) · ${plan.actionSummary}';
      }
      _commandCtrl.clear();
    });

    await _recordActivity(
      category: plan.markDelivered ? 'delivery' : 'voice',
      badgeText: plan.markDelivered ? 'DELIVERED' : 'VOICE ENTRY',
      title: 'Voice ($_selectedVoiceLang): "${plan.originalCommand}"',
      subtitle:
          '${plan.targetHouse.code} · Door ${plan.targetHouse.doorNo} — ${plan.targetHouse.name} · ${plan.actionSummary} (${_formatShortDate(plan.startDate)})',
      houseId: plan.targetHouse.id,
      undoSnapshot: undoSnapshot,
    );

    await _speakConfirmationInSelectedLanguage(
      plan.spokenConfirmation,
      voiceLang: _selectedVoiceLang,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: _emerald,
        content: Text(
          'Saved (${_voiceLangLabels[_selectedVoiceLang]}): Door ${plan.targetHouse.doorNo} (${plan.targetHouse.name}) · ${plan.actionSummary}',
        ),
      ),
    );
  }

  Future<void> _openVoiceSheetAndConfirm() async {
    if (_houses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add a house first using "+ House".'),
        ),
      );
      return;
    }

    await _ensureMicReady(forceReinit: !_speechAvailable);
    if (!mounted) return;

    HouseCustomer? manualHouseOverride;
    _ParsedVoicePlan? previewPlan = _commandCtrl.text.trim().isNotEmpty
        ? _parseCommandToPlan(_commandCtrl.text)
        : null;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _milkCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            Future<void> startOrStopMic() async {
              if (_isListening) {
                await _speech.stop();
                final finalCmd = _commandCtrl.text.trim();
                final parsed = _parseCommandToPlan(
                  finalCmd,
                  overrideHouse: manualHouseOverride,
                );
                setSheetState(() {
                  _isListening = false;
                  previewPlan = parsed;
                });
                if (mounted) setState(() {});
                if (parsed != null) {
                  if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                  await _commitParsedVoicePlan(parsed);
                }
                return;
              }

              final ready = await _ensureMicReady(forceReinit: true);
              if (!ready) {
                if (sheetCtx.mounted) {
                  ScaffoldMessenger.of(sheetCtx).showSnackBar(
                    const SnackBar(
                      content: Text(
                          'Mic/speech locale unavailable. Type or tap a quick command below.'),
                    ),
                  );
                }
                return;
              }

              setSheetState(() {
                _isListening = true;
                _commandCtrl.clear();
                previewPlan = null;
              });
              if (mounted) setState(() {});

              await _speech.listen(
                localeId: _activeLocaleId ?? _selectedVoiceLang,
                listenFor: const Duration(seconds: 18),
                pauseFor: const Duration(seconds: 3),
                listenOptions: stt.SpeechListenOptions(
                  listenMode: stt.ListenMode.dictation,
                  partialResults: true,
                  cancelOnError: false,
                ),
                onResult: (res) async {
                  if (!sheetCtx.mounted) return;
                  final words = res.recognizedWords;
                  final parsed = _parseCommandToPlan(
                    words,
                    overrideHouse: manualHouseOverride,
                  );
                  setSheetState(() {
                    _commandCtrl.text = words;
                    previewPlan = parsed;
                    if (res.finalResult) {
                      _isListening = false;
                    }
                  });
                  if (mounted) setState(() {});

                  if (res.finalResult && parsed != null) {
                    if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                    await _commitParsedVoicePlan(parsed);
                  }
                },
              );
            }

            final bottomInset = MediaQuery.of(sheetCtx).viewInsets.bottom;

            return Padding(
              padding: EdgeInsets.fromLTRB(18, 12, 18, bottomInset + 20),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFCBD5E1),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Voice Entry & Confirm',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: _dairySlate,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () async {
                            if (_isListening) {
                              await _speech.stop();
                              _isListening = false;
                            }
                            if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                          },
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Select Voice Language',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedVoiceLang,
                      isDense: true,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: _warmBorder),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: _warmBorder),
                        ),
                      ),
                      items: _voiceLangLabels.entries
                          .map(
                            (entry) => DropdownMenuItem<String>(
                              value: entry.key,
                              child: Text(
                                entry.value,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: _dairySlate,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (newLang) async {
                        if (newLang == null) return;
                        final bestLocale = await _resolveBestLocale(newLang,
                            forTts: false);
                        setSheetState(() {
                          _selectedVoiceLang = newLang;
                          _activeLocaleId = bestLocale;
                          if (_commandCtrl.text.trim().isNotEmpty) {
                            previewPlan = _parseCommandToPlan(
                              _commandCtrl.text,
                              overrideHouse: manualHouseOverride,
                            );
                          }
                        });
                        if (mounted) setState(() {});
                        if (_isListening) {
                          await _speech.stop();
                          setSheetState(() => _isListening = false);
                        }
                        await _persistAll();
                      },
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _commandCtrl,
                            style: const TextStyle(
                                fontSize: 13, color: _dairySlate),
                            onChanged: (val) {
                              setSheetState(() {
                                previewPlan = _parseCommandToPlan(
                                  val,
                                  overrideHouse: manualHouseOverride,
                                );
                              });
                            },
                            decoration: InputDecoration(
                              isDense: true,
                              filled: true,
                              fillColor: Colors.white,
                              hintText: _selectedVoiceLang == 'ta_IN'
                                  ? 'உதா: இரவு 1 லிட்டர்'
                                  : _selectedVoiceLang == 'te_IN'
                                      ? 'ఉదా: రాత్రి 1 లీటర్'
                                      : 'e.g. night 1 liter',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide:
                                    const BorderSide(color: _warmBorder),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: startOrStopMic,
                          style: FilledButton.styleFrom(
                            backgroundColor: _isListening
                                ? Colors.red.shade600
                                : _emerald,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Icon(
                            _isListening ? Icons.stop : Icons.mic,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: (_selectedVoiceLang == 'ta_IN'
                                ? [
                                    'காலை 1 லிட்டர்',
                                    'மாலை 1 லிட்டர்',
                                    'இரவு 1 லிட்டர்',
                                  ]
                                : _selectedVoiceLang == 'te_IN'
                                    ? [
                                        'ఉదయం 1 లీటర్',
                                        'సాయంత్రం 1 లీటర్',
                                        'రాత్రి 1 లీటర్',
                                      ]
                                    : [
                                        'morning 1 liter',
                                        'evening 1 liter',
                                        'night 1 liter',
                                      ])
                            .map((sample) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ActionChip(
                              backgroundColor: Colors.white,
                              side: const BorderSide(color: _warmBorder),
                              label: Text(sample,
                                  style: const TextStyle(fontSize: 11)),
                              onPressed: () {
                                setSheetState(() {
                                  _commandCtrl.text = sample;
                                  previewPlan = _parseCommandToPlan(
                                    sample,
                                    overrideHouse: manualHouseOverride,
                                  );
                                });
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    if (previewPlan != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _emerald, width: 1.4),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.verified_outlined,
                                    color: _emerald, size: 18),
                                const SizedBox(width: 6),
                                const Expanded(
                                  child: Text(
                                    'CONFIRM ENTRY DETAILS',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: _emerald,
                                    ),
                                  ),
                                ),
                                DropdownButton<String>(
                                  value: previewPlan!.targetHouse.id,
                                  isDense: true,
                                  underline: const SizedBox.shrink(),
                                  items: _houses
                                      .map((h) => DropdownMenuItem(
                                            value: h.id,
                                            child: Text(
                                              'Door ${h.doorNo} (${h.name})',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ))
                                      .toList(),
                                  onChanged: (newId) {
                                    if (newId == null) return;
                                    final found = _findHouseById(newId);
                                    if (found != null) {
                                      setSheetState(() {
                                        manualHouseOverride = found;
                                        previewPlan = _parseCommandToPlan(
                                          _commandCtrl.text,
                                          overrideHouse: found,
                                        );
                                      });
                                    }
                                  },
                                ),
                              ],
                            ),
                            const Divider(height: 16),
                            _confirmDetailRow(
                              'Action',
                              previewPlan!.actionSummary,
                            ),
                            const SizedBox(height: 4),
                            _confirmDetailRow(
                              'Date Range',
                              previewPlan!.daysCount > 1
                                  ? '${_formatShortDate(previewPlan!.startDate)} – ${_formatShortDate(previewPlan!.endDate)} (${previewPlan!.daysCount} Days)'
                                  : _formatFullDate(previewPlan!.startDate),
                            ),
                            const SizedBox(height: 4),
                            _confirmDetailRow(
                              'Resumes Normal',
                              _formatShortDate(previewPlan!.resumeDate),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  IconButton(
                                    onPressed: () =>
                                        _speakConfirmationInSelectedLanguage(
                                      previewPlan!.spokenConfirmation,
                                      voiceLang: _selectedVoiceLang,
                                    ),
                                    icon: const Icon(Icons.volume_up,
                                        color: _emerald, size: 20),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      previewPlan!.spokenConfirmation,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: _dairySlate,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () {
                                      setSheetState(() {
                                        _commandCtrl.clear();
                                        previewPlan = null;
                                      });
                                    },
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: _dairySlate,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 12),
                                    ),
                                    child: const Text('Clear'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 2,
                                  child: FilledButton.icon(
                                    onPressed: () async {
                                      final toSave = previewPlan!;
                                      if (sheetCtx.mounted) {
                                        Navigator.pop(sheetCtx);
                                      }
                                      await _commitParsedVoicePlan(toSave);
                                    },
                                    style: FilledButton.styleFrom(
                                      backgroundColor: _emerald,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 12),
                                    ),
                                    icon: const Icon(Icons.check_circle,
                                        size: 18),
                                    label: const Text(
                                      'Confirm & Save',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _confirmDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 105,
          child: Text(
            '$label:',
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF475569),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              color: _dairySlate,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _undoLogEntry(ActivityLogEntry entry) async {
    final snap = entry.undoSnapshot;
    if (snap == null || snap.isEmpty) return;

    setState(() {
      snap.forEach((dateStr, inner) {
        _recordsByDate.putIfAbsent(dateStr, () => {});
        inner.forEach((houseId, recJson) {
          _recordsByDate[dateStr]![houseId] =
              DayHouseRecord.fromJson(Map<String, dynamic>.from(recJson));
        });
      });
    });

    await _recordActivity(
      category: 'status',
      badgeText: 'UNDO APPLIED',
      title: 'Reverted: ${entry.title}',
      subtitle: 'Restored previous schedule values',
      houseId: entry.houseId,
    );
  }

  Future<void> _openCalendarDateModal(DateTime clickedDate) async {
    final defaultFrom = _dateOnly(clickedDate);
    final defaultTo = _dateOnly(clickedDate).add(const Duration(days: 4));
    final dayNotices = _dayNoticesForDate(clickedDate);

    String searchQuery = '';
    String filterTab = 'all';

    final Map<String, PlanPreset> presetByHouse = {
      for (final h in _houses)
        h.id: h.activePlan?.preset ?? PlanPreset.defaultPlan,
    };
    final Map<String, DateTime> fromByHouse = {
      for (final h in _houses)
        h.id: h.activePlan != null
            ? _dateOnly(h.activePlan!.fromDate)
            : defaultFrom,
    };
    final Map<String, DateTime> toByHouse = {
      for (final h in _houses)
        h.id: h.activePlan != null ? _dateOnly(h.activePlan!.toDate) : defaultTo,
    };

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final filteredHouses = _houses.where((h) {
              final q = searchQuery.trim().toLowerCase();
              final matchesSearch = q.isEmpty ||
                  h.name.toLowerCase().contains(q) ||
                  h.doorNo.toLowerCase().contains(q) ||
                  h.code.toLowerCase().contains(q) ||
                  h.phone.toLowerCase().contains(q) ||
                  h.routeAddress.toLowerCase().contains(q) ||
                  h.googleMapUrl.toLowerCase().contains(q);
              if (!matchesSearch) return false;

              final p = presetByHouse[h.id] ?? PlanPreset.defaultPlan;
              if (filterTab == 'noMilk') {
                return p == PlanPreset.noMilk;
              }
              if (filterTab == 'modified') {
                return p != PlanPreset.defaultPlan;
              }
              return true;
            }).toList();

            final noMilkCount = _houses
                .where((h) => presetByHouse[h.id] == PlanPreset.noMilk)
                .length;

            final modifiedCount = _houses
                .where((h) =>
                    (presetByHouse[h.id] ?? PlanPreset.defaultPlan) !=
                    PlanPreset.defaultPlan)
                .length;

            return Dialog(
              backgroundColor: _milkCard,
              insetPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: 560, maxHeight: 740),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 16, 12, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _formatFullDate(clickedDate),
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    color: _dairySlate,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Tomorrow & Future Plan Entry',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(ctx),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                    ),
                    if (dayNotices.isNotEmpty)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.fromLTRB(18, 0, 18, 10),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFF59E0B)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Schedule Notices (Leave / Missed / Extra / Voice)',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF92400E),
                              ),
                            ),
                            const SizedBox(height: 4),
                            ...dayNotices.map(
                              (n) => Text(
                                '• $n',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF78350F),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: _houses.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text(
                                      'No houses added yet.',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: _dairySlate,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    FilledButton.icon(
                                      style: FilledButton.styleFrom(
                                          backgroundColor: _emerald),
                                      onPressed: () {
                                        Navigator.pop(ctx);
                                        _openAddOrEditHouseDialog();
                                      },
                                      icon: const Icon(Icons.add, size: 16),
                                      label: const Text('Add First House'),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : ListView(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 18),
                              children: [
                                TextField(
                                  onChanged: (v) =>
                                      setModalState(() => searchQuery = v),
                                  decoration: InputDecoration(
                                    isDense: true,
                                    filled: true,
                                    fillColor: Colors.white,
                                    hintText:
                                        'Search person by name, door, code, route...',
                                    prefixIcon:
                                        const Icon(Icons.search, size: 18),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide:
                                          const BorderSide(color: _warmBorder),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: [
                                      _modalFilterPill(
                                        'All (${_houses.length})',
                                        filterTab == 'all',
                                        () => setModalState(
                                            () => filterTab = 'all'),
                                      ),
                                      _modalFilterPill(
                                        'Tomorrow Plans',
                                        filterTab == 'tomorrow',
                                        () {
                                          final tmrw = _dateOnly(DateTime.now())
                                              .add(const Duration(days: 1));
                                          setModalState(() {
                                            filterTab = 'tomorrow';
                                            for (final h in _houses) {
                                              fromByHouse[h.id] = tmrw;
                                              if ((toByHouse[h.id] ?? tmrw)
                                                  .isBefore(tmrw)) {
                                                toByHouse[h.id] = tmrw;
                                              }
                                            }
                                          });
                                        },
                                      ),
                                      _modalFilterPill(
                                        'No Milk ($noMilkCount)',
                                        filterTab == 'noMilk',
                                        () => setModalState(
                                            () => filterTab = 'noMilk'),
                                      ),
                                      _modalFilterPill(
                                        'Modified Qty ($modifiedCount)',
                                        filterTab == 'modified',
                                        () => setModalState(
                                            () => filterTab = 'modified'),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                ...filteredHouses.map((h) {
                                  final currentPreset = presetByHouse[h.id] ??
                                      PlanPreset.defaultPlan;
                                  final hFrom =
                                      fromByHouse[h.id] ?? defaultFrom;
                                  final rawTo = toByHouse[h.id] ?? defaultTo;
                                  final hTo =
                                      rawTo.isBefore(hFrom) ? hFrom : rawTo;
                                  final hDays = hTo.difference(hFrom).inDays + 1;
                                  final previewRec =
                                      _buildRecordForPreset(h, currentPreset);
                                  final dotCol = _dotColorForHouse(h);

                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: _warmBorder),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              width: 10,
                                              height: 10,
                                              decoration: BoxDecoration(
                                                color: dotCol,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                '${h.code} · Door ${h.doorNo} — ${h.name}',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 14,
                                                  color: _dairySlate,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              '₹${h.ratePerLiter.toStringAsFixed(0)}/L',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12,
                                                color: Color(0xFF0284C7),
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (h.routeAddress
                                            .trim()
                                            .isNotEmpty) ...[
                                          const SizedBox(height: 3),
                                          Text(
                                            'Route: ${h.routeAddress}',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: Color(0xFF475569),
                                            ),
                                          ),
                                        ],
                                        const SizedBox(height: 4),
                                        Text(
                                          'Morn: ${_slotPreviewText(previewRec.morning)} · Eve: ${_slotPreviewText(previewRec.evening)} · Night: ${_slotPreviewText(previewRec.night)}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: Color(0xFF64748B),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: OutlinedButton.icon(
                                                onPressed: () async {
                                                  final picked =
                                                      await showDatePicker(
                                                    context: ctx,
                                                    initialDate: hFrom,
                                                    firstDate: DateTime(2024),
                                                    lastDate: DateTime(2030),
                                                  );
                                                  if (picked != null) {
                                                    setModalState(() {
                                                      final dFrom =
                                                          _dateOnly(picked);
                                                      fromByHouse[h.id] = dFrom;
                                                      if (hTo.isBefore(dFrom)) {
                                                        toByHouse[h.id] = dFrom;
                                                      }
                                                    });
                                                  }
                                                },
                                                icon: const Icon(
                                                    Icons.calendar_today,
                                                    size: 13),
                                                label: Text(
                                                  'From: ${_formatShortDate(hFrom)}',
                                                  style: const TextStyle(
                                                      fontSize: 11),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: OutlinedButton.icon(
                                                onPressed: () async {
                                                  final picked =
                                                      await showDatePicker(
                                                    context: ctx,
                                                    initialDate: hTo,
                                                    firstDate: hFrom,
                                                    lastDate: DateTime(2030),
                                                  );
                                                  if (picked != null) {
                                                    setModalState(() {
                                                      toByHouse[h.id] =
                                                          _dateOnly(picked);
                                                    });
                                                  }
                                                },
                                                icon: const Icon(
                                                    Icons.calendar_today,
                                                    size: 13),
                                                label: Text(
                                                  'To: ${_formatShortDate(hTo)}',
                                                  style: const TextStyle(
                                                      fontSize: 11),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 6),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFFEF3C7),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                '$hDays d',
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                  color: Color(0xFF92400E),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'Plan (${_formatShortDate(hFrom)} – ${_formatShortDate(hTo)}): ${_presetLabel(currentPreset)}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: _emerald,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 6,
                                          children: PlanPreset.values
                                              .where((p) =>
                                                  p != PlanPreset.defaultPlan)
                                              .followedBy(
                                                  [PlanPreset.defaultPlan]).map(
                                                  (presetOption) {
                                            final isActive =
                                                currentPreset == presetOption;
                                            return InkWell(
                                              onTap: () {
                                                setModalState(() {
                                                  presetByHouse[h.id] =
                                                      presetOption;
                                                });
                                              },
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 9,
                                                        vertical: 5),
                                                decoration: BoxDecoration(
                                                  color: isActive
                                                      ? const Color(0xFFD1FAE5)
                                                      : const Color(0xFFF8FAFC),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  border: Border.all(
                                                    color: isActive
                                                        ? _emerald
                                                        : const Color(
                                                            0xFFCBD5E1),
                                                  ),
                                                ),
                                                child: Text(
                                                  _presetLabel(presetOption),
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                    color: isActive
                                                        ? _emerald
                                                        : _dairySlate,
                                                  ),
                                                ),
                                              ),
                                            );
                                          }).toList(),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                              ],
                            ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                      decoration: const BoxDecoration(
                        border: Border(top: BorderSide(color: _warmBorder)),
                      ),
                      child: Row(
                        children: [
                          FilledButton.icon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              setState(() {
                                _selectedDate = defaultFrom;
                                _navIndex = 0;
                              });
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF059669),
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(Icons.grid_on, size: 15),
                            label: const Text('Timetable',
                                style: TextStyle(fontSize: 12)),
                          ),
                          const Spacer(),
                          if (_houses.isNotEmpty)
                            FilledButton(
                              onPressed: () async {
                                for (final h in _houses) {
                                  final chosen = presetByHouse[h.id] ??
                                      PlanPreset.defaultPlan;
                                  final cFrom =
                                      fromByHouse[h.id] ?? defaultFrom;
                                  final cTo = toByHouse[h.id] ?? defaultTo;
                                  await _applyPersonCustomPlan(
                                    house: h,
                                    preset: chosen,
                                    fromDate: cFrom,
                                    toDate: cTo,
                                  );
                                }
                                if (ctx.mounted) Navigator.pop(ctx);
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: _emerald,
                                foregroundColor: Colors.white,
                              ),
                              child: const Text('Save Plan',
                                  style: TextStyle(fontSize: 12)),
                            ),
                          const SizedBox(width: 6),
                          OutlinedButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Close',
                                style: TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _modalFilterPill(String label, bool active, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: active ? _dairySlate : Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: active ? _dairySlate : _warmBorder),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: active ? Colors.white : _dairySlate,
            ),
          ),
        ),
      ),
    );
  }

  String _slotPreviewText(SlotEntry e) {
    if (e.status == SlotStatus.none) return '—';
    if (e.status == SlotStatus.noMilk) return 'No Milk';
    return '${_fmtL(e.liters)}L';
  }

  Future<void> _openAddOrEditHouseDialog({HouseCustomer? existing}) async {
    final isEdit = existing != null;
    final codeCtrl = TextEditingController(
        text: existing?.code ?? '#${101 + _houses.length}');
    final doorCtrl = TextEditingController(text: existing?.doorNo ?? '');
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final routeAddrCtrl =
        TextEditingController(text: existing?.routeAddress ?? '');
    final initialMapValue = (existing?.googleMapUrl.trim().isNotEmpty ?? false)
        ? existing!.googleMapUrl.trim()
        : '';
    final houseMapCtrl = TextEditingController(text: initialMapValue);
    final rateCtrl = TextEditingController(
        text: existing?.ratePerLiter.toStringAsFixed(0) ?? '44');
    final mornCtrl = TextEditingController(
        text: existing != null ? _fmtL(existing.defaultMorningL) : '1.0');
    final eveCtrl = TextEditingController(
        text: existing != null ? _fmtL(existing.defaultEveningL) : '0');
    final nightCtrl = TextEditingController(
        text: existing != null ? _fmtL(existing.defaultNightL) : '0');

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final hasSavedHouseMap = !_isGenericMapsHome(houseMapCtrl.text);
          final activeMapUrl = _resolveIndividualLocationUrl(
            savedMapLink: houseMapCtrl.text,
            routeAddress: routeAddrCtrl.text,
            doorNo: doorCtrl.text,
            customerName: nameCtrl.text,
          );

          return AlertDialog(
            backgroundColor: _milkCard,
            title: Text(isEdit ? 'Edit Customer House' : 'Add Customer House'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: codeCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Code (#101)'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: doorCtrl,
                          onChanged: (_) => setDialogState(() {}),
                          decoration:
                              const InputDecoration(labelText: 'Door No'),
                        ),
                      ),
                    ],
                  ),
                  TextField(
                    controller: nameCtrl,
                    onChanged: (_) => setDialogState(() {}),
                    decoration:
                        const InputDecoration(labelText: 'Customer Name'),
                  ),
                  TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration:
                        const InputDecoration(labelText: 'Phone Number'),
                  ),
                  TextField(
                    controller: routeAddrCtrl,
                    onChanged: (_) => setDialogState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Route Address',
                      hintText: 'Street / Area / Landmark',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F9FF),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFBAE6FD)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Google Location (Individual House)',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: _dairySlate,
                              ),
                            ),
                            Text(
                              hasSavedHouseMap
                                  ? 'Saved for this house'
                                  : 'Uses house address',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: hasSavedHouseMap
                                    ? _emerald
                                    : const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        InkWell(
                          onTap: () => _launchMapsUrl(activeMapUrl),
                          child: Row(
                            children: [
                              const Icon(Icons.location_on,
                                  size: 17, color: Color(0xFF0284C7)),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Google Location · $activeMapUrl',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF0284C7),
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: houseMapCtrl,
                          onChanged: (_) => setDialogState(() {}),
                          decoration: const InputDecoration(
                            isDense: true,
                            labelText: 'Saved House Google Map Link / Pin',
                            hintText: 'Paste house Google Maps link or location',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  TextField(
                    controller: rateCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Rate (₹/L)'),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: mornCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Morn (L)'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: eveCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Eve (L)'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: nightCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Night (L)'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: _emerald),
                onPressed: () async {
                  final door = doorCtrl.text.trim();
                  final name = nameCtrl.text.trim();
                  if (door.isEmpty || name.isEmpty) return;

                  final cleanedMapInput = _isGenericMapsHome(houseMapCtrl.text)
                      ? ''
                      : houseMapCtrl.text.trim();

                  if (isEdit) {
                    final updated = existing.copyWith(
                      code: codeCtrl.text.trim().isEmpty
                          ? existing.code
                          : codeCtrl.text.trim(),
                      doorNo: door,
                      name: name,
                      phone: phoneCtrl.text.trim(),
                      routeAddress: routeAddrCtrl.text.trim(),
                      googleMapUrl: cleanedMapInput,
                      ratePerLiter: double.tryParse(rateCtrl.text.trim()) ??
                          existing.ratePerLiter,
                      defaultMorningL: double.tryParse(mornCtrl.text.trim()) ??
                          existing.defaultMorningL,
                      defaultEveningL: double.tryParse(eveCtrl.text.trim()) ??
                          existing.defaultEveningL,
                      defaultNightL: double.tryParse(nightCtrl.text.trim()) ??
                          existing.defaultNightL,
                    );
                    setState(() {
                      final idx =
                          _houses.indexWhere((h) => h.id == existing.id);
                      if (idx != -1) _houses[idx] = updated;
                    });
                    await _recordActivity(
                      category: 'owner',
                      badgeText: 'HOUSE UPDATED',
                      title:
                          'Updated ${updated.code} ${updated.doorNo} — ${updated.name}',
                      subtitle:
                          'Rate ₹${updated.ratePerLiter.toStringAsFixed(0)}/L · ${updated.routeAddress}${updated.googleMapUrl.isNotEmpty ? ' · ${updated.googleMapUrl}' : ''}',
                      houseId: updated.id,
                    );
                  } else {
                    final house = HouseCustomer(
                      id: 'h_${DateTime.now().millisecondsSinceEpoch}',
                      code: codeCtrl.text.trim().isEmpty
                          ? '#${101 + _houses.length}'
                          : codeCtrl.text.trim(),
                      doorNo: door,
                      name: name,
                      phone: phoneCtrl.text.trim(),
                      routeAddress: routeAddrCtrl.text.trim(),
                      googleMapUrl: cleanedMapInput,
                      ratePerLiter:
                          double.tryParse(rateCtrl.text.trim()) ?? 44.0,
                      defaultMorningL:
                          double.tryParse(mornCtrl.text.trim()) ?? 1.0,
                      defaultEveningL:
                          double.tryParse(eveCtrl.text.trim()) ?? 0.0,
                      defaultNightL:
                          double.tryParse(nightCtrl.text.trim()) ?? 0.0,
                    );
                    setState(() => _houses.add(house));
                    await _recordActivity(
                      category: 'owner',
                      badgeText: 'HOUSE ADDED',
                      title:
                          'Added ${house.code} ${house.doorNo} — ${house.name}',
                      subtitle:
                          'Rate ₹${house.ratePerLiter.toStringAsFixed(0)}/L · ${house.routeAddress}${house.googleMapUrl.isNotEmpty ? ' · ${house.googleMapUrl}' : ''}',
                      houseId: house.id,
                    );
                  }

                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: Text(isEdit ? 'Update House' : 'Save House'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openPersonProfileDialog(HouseCustomer house) async {
    DateTime planFrom = house.activePlan != null
        ? _dateOnly(house.activePlan!.fromDate)
        : _dateOnly(_selectedDate).add(const Duration(days: 1));
    DateTime planTo = house.activePlan != null
        ? _dateOnly(house.activePlan!.toDate)
        : planFrom.add(const Duration(days: 1));
    PlanPreset chosenPreset = house.activePlan?.preset ?? PlanPreset.extraHalfL;
    final resolvedMapLink = _googleMapsUrlForHouse(house);

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setProfileState) {
          final safeEnd = planTo.isBefore(planFrom) ? planFrom : planTo;
          final daySpan = safeEnd.difference(planFrom).inDays + 1;
          final houseLogs =
              _activityLogs.where((l) => l.houseId == house.id).take(8).toList();

          return AlertDialog(
            backgroundColor: _milkCard,
            title: Text('${house.code} · Door ${house.doorNo} — ${house.name}'),
            content: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rate: ₹${house.ratePerLiter.toStringAsFixed(0)}/L · Phone: ${house.phone.isEmpty ? "—" : house.phone}',
                      style: const TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Route Address: ${house.routeAddress.isEmpty ? "Not set" : house.routeAddress}',
                      style: const TextStyle(
                          fontSize: 12, color: Color(0xFF334155)),
                    ),
                    const SizedBox(height: 6),
                    OutlinedButton.icon(
                      onPressed: () => _launchMapsUrl(resolvedMapLink),
                      icon: const Icon(Icons.location_on,
                          size: 15, color: _emerald),
                      label: Text(
                        'Google Location · $resolvedMapLink',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: _emerald),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Default: Morn ${_fmtL(house.defaultMorningL)}L · Eve ${_fmtL(house.defaultEveningL)}L · Night ${_fmtL(house.defaultNightL)}L',
                      style: const TextStyle(
                          fontSize: 12, color: Color(0xFF475569)),
                    ),
                    const Divider(height: 18),
                    const Text(
                      'Upcoming Custom Milk Schedule Plan',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: _dairySlate,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final p = await showDatePicker(
                                context: ctx,
                                initialDate: planFrom,
                                firstDate: DateTime(2024),
                                lastDate: DateTime(2030),
                              );
                              if (p != null) {
                                setProfileState(() {
                                  planFrom = _dateOnly(p);
                                  if (planTo.isBefore(planFrom)) {
                                    planTo = planFrom;
                                  }
                                });
                              }
                            },
                            icon: const Icon(Icons.event, size: 14),
                            label: Text(
                              'From: ${_formatShortDate(planFrom)}',
                              style: const TextStyle(fontSize: 11),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final p = await showDatePicker(
                                context: ctx,
                                initialDate: safeEnd,
                                firstDate: planFrom,
                                lastDate: DateTime(2030),
                              );
                              if (p != null) {
                                setProfileState(() => planTo = _dateOnly(p));
                              }
                            },
                            icon: const Icon(Icons.event_available, size: 14),
                            label: Text(
                              'To: ${_formatShortDate(safeEnd)} ($daySpan d)',
                              style: const TextStyle(fontSize: 11),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: PlanPreset.values.map((preset) {
                        final active = chosenPreset == preset;
                        return InkWell(
                          onTap: () {
                            setProfileState(() => chosenPreset = preset);
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 5),
                            decoration: BoxDecoration(
                              color: active
                                  ? const Color(0xFFD1FAE5)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: active ? _emerald : _warmBorder,
                              ),
                            ),
                            child: Text(
                              _presetLabel(preset),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: active ? _emerald : _dairySlate,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style:
                            FilledButton.styleFrom(backgroundColor: _emerald),
                        onPressed: () async {
                          await _applyPersonCustomPlan(
                            house: house,
                            preset: chosenPreset,
                            fromDate: planFrom,
                            toDate: safeEnd,
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        icon: const Icon(Icons.check, size: 16),
                        label: Text(
                          'Apply ${_presetLabel(chosenPreset)} (${_formatShortDate(planFrom)} – ${_formatShortDate(safeEnd)})',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                    const Divider(height: 18),
                    const Text(
                      'Recent Customer Activity',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    if (houseLogs.isEmpty)
                      const Text(
                        'No recent logs for this house yet.',
                        style:
                            TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      )
                    else
                      ...houseLogs.map(
                        (l) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '• [${l.badgeText}] ${l.title} (${_formatShortDate(l.timestamp)})',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  _openAddOrEditHouseDialog(existing: house);
                },
                child: const Text('Edit House'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: _dairySlate),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_ownerSignedIn) {
      return Scaffold(
        backgroundColor: _creamBg,
        body: _CowThemeBackground(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: _buildOpeningLoginScreen(),
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _creamBg,
      body: Column(
        children: [
          _buildTopDairyHeader(),
          Expanded(
            child: _CowThemeBackground(child: _buildActiveTabBody()),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openVoiceSheetAndConfirm,
        backgroundColor: _isListening ? Colors.red.shade600 : _emerald,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        icon: Icon(_isListening ? Icons.graphic_eq : Icons.mic),
        label: const Text(
          'Voice Entry',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _navIndex,
        onDestinationSelected: (i) => setState(() => _navIndex = i),
        backgroundColor: _milkCard,
        indicatorColor: const Color(0xFFD1FAE5),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.grid_on_outlined),
            selectedIcon: Icon(Icons.grid_on, color: _emerald),
            label: 'Timetable',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_today_outlined),
            selectedIcon: Icon(Icons.calendar_today, color: _emerald),
            label: 'Calendar',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_outlined),
            selectedIcon: Icon(Icons.receipt, color: _emerald),
            label: 'Log',
          ),
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: _emerald),
            label: 'Houses',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long, color: _emerald),
            label: 'Billing',
          ),
        ],
      ),
    );
  }

  Widget _buildTopDairyHeader() {
    return Container(
      decoration: const BoxDecoration(
        color: _headerWarmCream,
        border: Border(bottom: BorderSide(color: _warmBorder, width: 1.2)),
      ),
      padding: EdgeInsets.fromLTRB(
        14,
        MediaQuery.of(context).padding.top + 8,
        14,
        10,
      ),
      child: Row(
        children: [
          const _CowMilkBadge(size: 40),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'MilkRoute Voice',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _dairySlate,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'Morning · Evening · Night',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Color(0xFF64748B), fontSize: 11),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: _openOwnerAccountDialog,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFEFE8D8),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _warmBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.verified_user_outlined,
                      color: _emerald, size: 14),
                  const SizedBox(width: 4),
                  Text(
                    _ownerLoginId,
                    style: const TextStyle(
                      color: _dairySlate,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          FilledButton.icon(
            onPressed: () => _openAddOrEditHouseDialog(),
            style: FilledButton.styleFrom(
              backgroundColor: _emerald,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.add, size: 16),
            label: const Text(
              'House',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOpeningLoginScreen() {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
        decoration: BoxDecoration(
          color: _milkCard,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFEAE2CF)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x141E293B),
              blurRadius: 24,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(child: _CowMilkBadge(size: 70)),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFF3ECE0),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() {
                        _isNewUserLogMode = false;
                        _authError = null;
                      }),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: !_isNewUserLogMode
                              ? Colors.white
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.check_circle,
                              size: 15,
                              color: !_isNewUserLogMode
                                  ? _emerald
                                  : const Color(0xFF64748B),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Owner Sign In',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: !_isNewUserLogMode
                                    ? _dairySlate
                                    : const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() {
                        _isNewUserLogMode = true;
                        _authError = null;
                      }),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: _isNewUserLogMode
                              ? Colors.white
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.person_outline,
                              size: 15,
                              color: _isNewUserLogMode
                                  ? _emerald
                                  : const Color(0xFF64748B),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'New User Login',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: _isNewUserLogMode
                                    ? _dairySlate
                                    : const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Column(
                children: [
                  Text(
                    _isNewUserLogMode ? 'New User Log' : 'Owner Login',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _isNewUserLogMode
                        ? 'Create New User ID & Password for MilkRoute Voice'
                        : 'Authorized Access to MilkRoute Voice',
                    style:
                        const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (!_isNewUserLogMode) ...[
              const Text(
                'User ID / Owner ID',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _dairySlate),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _loginUserIdCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: Colors.white,
                  hintText: 'GAUT_01',
                  prefixIcon: const Icon(Icons.assignment_ind_outlined,
                      size: 18, color: Color(0xFF64748B)),
                  suffixIcon:
                      const Icon(Icons.check_circle, color: _emerald, size: 18),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE2D9C5)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Password',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _dairySlate),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _loginPasswordCtrl,
                obscureText: _obscurePassword,
                onSubmitted: (_) => _handleOwnerSignIn(),
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: Colors.white,
                  hintText: 'Default: milk123',
                  prefixIcon: const Icon(Icons.vpn_key_outlined,
                      size: 18, color: Color(0xFF64748B)),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 18,
                      color: const Color(0xFF64748B),
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE2D9C5)),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: Checkbox(
                      value: _rememberOwnerId,
                      activeColor: _emerald,
                      onChanged: (v) =>
                          setState(() => _rememberOwnerId = v ?? true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text('Remember ID', style: TextStyle(fontSize: 12)),
                  const Spacer(),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _authError =
                            'Default owner password for GAUT_01 is milk123';
                      });
                    },
                    child: const Text(
                      'Forgot Password?',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _emerald,
                      ),
                    ),
                  ),
                ],
              ),
            ] else ...[
              const Text(
                'New User ID',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _dairySlate),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _newUserIdCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: Colors.white,
                  hintText: 'e.g. STAFF_02',
                  prefixIcon:
                      const Icon(Icons.assignment_ind_outlined, size: 18),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE2D9C5)),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Create Password',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _dairySlate),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _newUserPassCtrl,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: Colors.white,
                  hintText: 'Enter new password',
                  prefixIcon: const Icon(Icons.vpn_key_outlined, size: 18),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE2D9C5)),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Confirm Password',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _dairySlate),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _confirmNewUserPassCtrl,
                obscureText: _obscurePassword,
                onSubmitted: (_) => _handleRegisterNewUserLog(),
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: Colors.white,
                  hintText: 'Re-enter password',
                  prefixIcon: const Icon(Icons.lock_outline, size: 18),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE2D9C5)),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: Checkbox(
                      value: _agreeNewUserPolicy,
                      activeColor: _emerald,
                      onChanged: (v) =>
                          setState(() => _agreeNewUserPolicy = v ?? true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'I agree to Terms of Use & Access Policy',
                      style: TextStyle(fontSize: 12, color: _dairySlate),
                    ),
                  ),
                ],
              ),
            ],
            if (_authError != null) ...[
              const SizedBox(height: 8),
              Text(
                _authError!,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFFDC2626),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _isNewUserLogMode
                    ? _handleRegisterNewUserLog
                    : _handleOwnerSignIn,
                style: FilledButton.styleFrom(
                  backgroundColor: _emerald,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.vpn_key, size: 17),
                label: Text(
                  _isNewUserLogMode
                      ? 'Create New User Log & Sign In'
                      : 'Sign In to Activity Log',
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: TextButton(
                onPressed: () => setState(() {
                  _isNewUserLogMode = !_isNewUserLogMode;
                  _authError = null;
                }),
                child: Text(
                  _isNewUserLogMode
                      ? '← Already have an ID? Back to Owner Sign In'
                      : '+ Create New User ID / Register New User Log',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _emerald,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveTabBody() {
    switch (_navIndex) {
      case 0:
        return _buildTimetableView();
      case 1:
        return _buildCalendarView();
      case 2:
        return _buildActivityLogView();
      case 3:
        return _buildHousesView();
      case 4:
      default:
        return _buildBillingView();
    }
  }

  Widget _buildTimetableView() {
    int mornCount = 0;
    int eveCount = 0;
    int nightCount = 0;
    int noMilkCount = 0;
    int missedCount = 0;
    double forecastL = 0.0;
    double deliveredValue = 0.0;

    for (final h in _houses) {
      final rec = _effectiveRecordFor(h, _selectedDate);
      if (rec.morning.status == SlotStatus.delivered) {
        mornCount++;
        deliveredValue += rec.morning.liters * h.ratePerLiter;
      }
      if (rec.evening.status == SlotStatus.delivered) {
        eveCount++;
        deliveredValue += rec.evening.liters * h.ratePerLiter;
      }
      if (rec.night.status == SlotStatus.delivered) {
        nightCount++;
        deliveredValue += rec.night.liters * h.ratePerLiter;
      }
      if (rec.morning.status == SlotStatus.noMilk ||
          rec.evening.status == SlotStatus.noMilk ||
          rec.night.status == SlotStatus.noMilk) {
        noMilkCount++;
      }
      if (rec.morning.status == SlotStatus.missed ||
          rec.evening.status == SlotStatus.missed ||
          rec.night.status == SlotStatus.missed) {
        missedCount++;
      }
      if (rec.morning.status == SlotStatus.pending ||
          rec.morning.status == SlotStatus.delivered) {
        forecastL += rec.morning.liters;
      }
      if (rec.evening.status == SlotStatus.pending ||
          rec.evening.status == SlotStatus.delivered) {
        forecastL += rec.evening.liters;
      }
      if (rec.night.status == SlotStatus.pending ||
          rec.night.status == SlotStatus.delivered) {
        forecastL += rec.night.liters;
      }
    }

    final filteredHouses = _houses.where((h) {
      final rec = _effectiveRecordFor(h, _selectedDate);
      switch (_timetableFilter) {
        case 'morning':
          return rec.morning.status != SlotStatus.none;
        case 'evening':
          return rec.evening.status != SlotStatus.none;
        case 'night':
          return rec.night.status != SlotStatus.none;
        case 'noMilk':
          return rec.morning.status == SlotStatus.noMilk ||
              rec.evening.status == SlotStatus.noMilk ||
              rec.night.status == SlotStatus.noMilk;
        case 'missed':
          return rec.morning.status == SlotStatus.missed ||
              rec.evening.status == SlotStatus.missed ||
              rec.night.status == SlotStatus.missed;
        default:
          return true;
      }
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 96),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: _milkCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _warmBorder),
          ),
          child: Row(
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => setState(() => _selectedDate =
                    _selectedDate.subtract(const Duration(days: 1))),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      _formatFullDate(_selectedDate),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: _dairySlate,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Forecast: ${_fmtL(forecastL)}L · Value: ₹${deliveredValue.toStringAsFixed(0)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _emerald,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      alignment: WrapAlignment.center,
                      children: [
                        _quickDateBtn('Today', _dateOnly(DateTime.now())),
                        _quickDateBtn(
                            'Tomorrow',
                            _dateOnly(DateTime.now())
                                .add(const Duration(days: 1))),
                        _quickDateBtn(
                            'Day After',
                            _dateOnly(DateTime.now())
                                .add(const Duration(days: 2))),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => setState(() =>
                    _selectedDate = _selectedDate.add(const Duration(days: 1))),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _counterTile('MORN', mornCount, const Color(0xFFFEF3C7),
                const Color(0xFFB45309)),
            const SizedBox(width: 5),
            _counterTile('EVE', eveCount, const Color(0xFFE0E7FF),
                const Color(0xFF3730A3)),
            const SizedBox(width: 5),
            _counterTile('NIGHT', nightCount, const Color(0xFFE7ECE4),
                const Color(0xFF2D3A30)),
            const SizedBox(width: 5),
            _counterTile('NO MILK', noMilkCount, const Color(0xFFFEF9C3),
                const Color(0xFF92400E)),
            const SizedBox(width: 5),
            _counterTile('MISSED', missedCount, const Color(0xFFFEE2E2),
                const Color(0xFFB91C1C)),
          ],
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _filterChip('All Houses', 'all'),
              _filterChip('Morning', 'morning'),
              _filterChip('Evening', 'evening'),
              _filterChip('Night', 'night'),
              _filterChip('No Milk', 'noMilk'),
              _filterChip('Missed', 'missed'),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Tap slot to toggle · Tap house for plan',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
              ),
            ),
            Text(
              '${filteredHouses.length} houses',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: _dairySlate,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_houses.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: _milkCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _warmBorder),
            ),
            child: Column(
              children: [
                const _CowMilkBadge(size: 56),
                const SizedBox(height: 12),
                const Text(
                  'No Houses Added Yet',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _dairySlate,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tap "+ House" to add customer door details, route, and Google Maps link.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: _emerald),
                  onPressed: () => _openAddOrEditHouseDialog(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add First House'),
                ),
              ],
            ),
          )
        else
          ...filteredHouses.map((h) {
            final rec = _effectiveRecordFor(h, _selectedDate);
            final dotCol = _dotColorForHouse(h);
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: _milkCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _warmBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: InkWell(
                      onTap: () => _openPersonProfileDialog(h),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: dotCol,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: _dairySlate,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  h.code,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  h.doorNo,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: _dairySlate,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            h.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12, color: Color(0xFF334155)),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '₹${h.ratePerLiter.toStringAsFixed(0)}/L${h.activePlan != null ? ' · ${h.activePlan!.label}' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: h.activePlan != null
                                  ? _emerald
                                  : const Color(0xFF0369A1),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    flex: 2,
                    child: _slotButton(h, SlotType.morning, rec.morning),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    flex: 2,
                    child: _slotButton(h, SlotType.evening, rec.evening),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    flex: 2,
                    child: _slotButton(h, SlotType.night, rec.night),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _quickDateBtn(String label, DateTime target) {
    final isSelected = _dateKey(_selectedDate) == _dateKey(target);
    return OutlinedButton(
      onPressed: () => setState(() => _selectedDate = target),
      style: OutlinedButton.styleFrom(
        backgroundColor: isSelected ? const Color(0xFFD1FAE5) : Colors.white,
        side: BorderSide(color: isSelected ? _emerald : _warmBorder),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: isSelected ? _emerald : _dairySlate,
        ),
      ),
    );
  }

  Widget _counterTile(String title, int count, Color bg, Color fg) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: _warmBorder),
        ),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(String label, String key) {
    final selected = _timetableFilter == key;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        selectedColor: _emerald,
        labelStyle: TextStyle(
          color: selected ? Colors.white : _dairySlate,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        onSelected: (_) => setState(() => _timetableFilter = key),
      ),
    );
  }

  Widget _slotButton(HouseCustomer h, SlotType slot, SlotEntry entry) {
    if (entry.status == SlotStatus.none) {
      return InkWell(
        onTap: () => _cycleSlotOnSelectedDate(h, slot),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 46,
          alignment: Alignment.center,
          child: const Text('—', style: TextStyle(color: Color(0xFF94A3B8))),
        ),
      );
    }

    Color bg = Colors.white;
    Color border = const Color(0xFFCBD5E1);
    Color text = _dairySlate;
    if (entry.status == SlotStatus.delivered) {
      bg = const Color(0xFFD1FAE5);
      border = _emerald;
      text = _emerald;
    } else if (entry.status == SlotStatus.noMilk) {
      bg = const Color(0xFFFEF9C3);
      border = const Color(0xFFEAB308);
      text = const Color(0xFF854D0E);
    } else if (entry.status == SlotStatus.missed) {
      bg = const Color(0xFFFEE2E2);
      border = const Color(0xFFEF4444);
      text = const Color(0xFFB91C1C);
    }

    return InkWell(
      onTap: () => _cycleSlotOnSelectedDate(h, slot),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: border),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                _statusLabel(entry.status),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: text,
                ),
              ),
            ),
            if (entry.liters > 0)
              Text(
                '${_fmtL(entry.liters)}L',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: text,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendarView() {
    final firstDay = DateTime(_calendarMonth.year, _calendarMonth.month, 1);
    final daysInMonth =
        DateTime(_calendarMonth.year, _calendarMonth.month + 1, 0).day;
    final startWeekday = firstDay.weekday % 7;
    final tmrwKey =
        _dateKey(_dateOnly(DateTime.now()).add(const Duration(days: 1)));
    final selectedNotices = _dayNoticesForDate(_selectedDate);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 96),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _milkCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _warmBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => setState(() => _calendarMonth = DateTime(
                          _calendarMonth.year, _calendarMonth.month - 1)),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          '${_monthName(_calendarMonth.month)} ${_calendarMonth.year}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: _dairySlate,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(() => _calendarMonth = DateTime(
                          _calendarMonth.year, _calendarMonth.month + 1)),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Person Dots · Tap any date for From–To Plan & Notices',
                  style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                ),
                if (_houses.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _houses.map((h) {
                        final col = _dotColorForHouse(h);
                        return Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: col,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'D${h.doorNo} ${h.name.split(' ').first}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: _dairySlate,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: startWeekday + daysInMonth,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                    childAspectRatio: 0.92,
                  ),
                  itemBuilder: (ctx, index) {
                    if (index < startWeekday) return const SizedBox.shrink();
                    final day = index - startWeekday + 1;
                    final date =
                        DateTime(_calendarMonth.year, _calendarMonth.month, day);
                    final dKey = _dateKey(date);
                    final isSelected = dKey == _dateKey(_selectedDate);
                    final isTomorrowVoiceMarked =
                        dKey == tmrwKey && _tomorrowVoiceMarks.containsKey(dKey);
                    final hasNotice = _dayNoticesForDate(date).isNotEmpty;

                    final activeDots = <Color>[];
                    for (final h in _houses) {
                      final rec = _effectiveRecordFor(h, date);
                      if (_isLeaveOrNoMilkRecord(rec) ||
                          _isMissedRecord(rec) ||
                          _isExtraOrModifiedRecord(h, rec)) {
                        activeDots.add(_dotColorForHouse(h));
                      }
                    }

                    return InkWell(
                      onTap: () {
                        setState(() => _selectedDate = date);
                        _openCalendarDateModal(date);
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 3, vertical: 4),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? _emerald
                              : (isTomorrowVoiceMarked
                                  ? const Color(0xFFECFDF5)
                                  : Colors.white),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isTomorrowVoiceMarked
                                ? _emerald
                                : (hasNotice
                                    ? const Color(0xFFF59E0B)
                                    : _warmBorder),
                            width: isTomorrowVoiceMarked ? 1.6 : 1.0,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$day',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: isSelected ? Colors.white : _dairySlate,
                              ),
                            ),
                            if (isTomorrowVoiceMarked)
                              Text(
                                'VOICE',
                                style: TextStyle(
                                  fontSize: 7,
                                  fontWeight: FontWeight.w900,
                                  color: isSelected ? Colors.white : _emerald,
                                ),
                              ),
                            const SizedBox(height: 2),
                            if (activeDots.isNotEmpty)
                              Wrap(
                                alignment: WrapAlignment.center,
                                spacing: 2,
                                runSpacing: 2,
                                children: activeDots
                                    .take(5)
                                    .map(
                                      (dotC) => Container(
                                        width: 5,
                                        height: 5,
                                        decoration: BoxDecoration(
                                          color: isSelected ? Colors.white : dotC,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _milkCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _warmBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Selected: ${_formatShortDate(_selectedDate)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: _dairySlate,
                        ),
                      ),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: _emerald),
                      onPressed: () => _openCalendarDateModal(_selectedDate),
                      child: const Text('Edit Plans'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_houses.isEmpty)
                  const Text(
                    'No houses added yet. Add a house to schedule milk plans.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  )
                else if (selectedNotices.isEmpty)
                  const Text(
                    'All houses on normal default schedule for this date.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  )
                else
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFF59E0B)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Day Notices (Leave / Missed / Extra / Voice)',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF92400E),
                          ),
                        ),
                        const SizedBox(height: 4),
                        ...selectedNotices.map(
                          (n) => Text(
                            '• $n',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF78350F),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 4),
                ..._houses.map((h) {
                  final planDesc = h.activePlan == null
                      ? 'Default Schedule'
                      : '${h.activePlan!.label} (${_formatShortDate(h.activePlan!.fromDate)} to ${_formatShortDate(h.activePlan!.toDate)})';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: _dotColorForHouse(h),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${h.code} · Door ${h.doorNo} (${h.name}): $planDesc',
                            style: const TextStyle(
                                fontSize: 12, color: Color(0xFF334155)),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityLogView() {
    final q = _logSearchQuery.trim().toLowerCase();
    final filtered = _activityLogs.where((item) {
      final matchesCategory =
          _logCategoryFilter == 'all' || item.category == _logCategoryFilter;
      final matchesSearch = q.isEmpty ||
          item.title.toLowerCase().contains(q) ||
          item.subtitle.toLowerCase().contains(q) ||
          item.badgeText.toLowerCase().contains(q) ||
          item.ownerId.toLowerCase().contains(q);
      return matchesCategory && matchesSearch;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 96),
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Activity & Delivery Log',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: _dairySlate,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Voice entries, delivery updates & future plans',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: _signOutOwnerSession,
              style: OutlinedButton.styleFrom(
                foregroundColor: _dairySlate,
                side: const BorderSide(color: _warmBorder),
              ),
              icon: const Icon(Icons.lock_outline, size: 15),
              label: const Text('Lock', style: TextStyle(fontSize: 11)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _logSearchCtrl,
          onChanged: (v) => setState(() => _logSearchQuery = v),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: Colors.white,
            hintText: 'Search logs by door, name, code, command...',
            prefixIcon: const Icon(Icons.search, size: 19),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _warmBorder),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _logCategoryChip('All (${_activityLogs.length})', 'all'),
              _logCategoryChip('Voice', 'voice'),
              _logCategoryChip('Deliveries', 'delivery'),
              _logCategoryChip('Future Plans', 'future'),
              _logCategoryChip('Status', 'status'),
              _logCategoryChip('Owner', 'owner'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: _milkCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _warmBorder),
            ),
            child: const Center(
              child: Text(
                'No matching activity logs found.',
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),
            ),
          )
        else
          ...filtered.map((item) {
            final hh = item.timestamp.hour.toString().padLeft(2, '0');
            final mm = item.timestamp.minute.toString().padLeft(2, '0');
            final linkedHouse = _findHouseById(item.houseId);
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _milkCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _warmBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD1FAE5),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          item.badgeText,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: _emerald,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${_formatShortDate(item.timestamp)} · $hh:$mm',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: _dairySlate,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${item.subtitle} · By: ${item.ownerId}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF475569),
                    ),
                  ),
                  if ((item.undoSnapshot != null &&
                          item.undoSnapshot!.isNotEmpty) ||
                      linkedHouse != null) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        if (item.undoSnapshot != null &&
                            item.undoSnapshot!.isNotEmpty)
                          OutlinedButton.icon(
                            onPressed: () => _undoLogEntry(item),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: const Color(0xFFFEF3C7),
                              foregroundColor: const Color(0xFF92400E),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 5),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: const Icon(Icons.undo, size: 13),
                            label: const Text('Undo',
                                style: TextStyle(fontSize: 11)),
                          ),
                        if (linkedHouse != null)
                          OutlinedButton.icon(
                            onPressed: () =>
                                _openPersonProfileDialog(linkedHouse),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 5),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: const Icon(Icons.search, size: 13),
                            label: const Text('Inspect',
                                style: TextStyle(fontSize: 11)),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _logCategoryChip(String label, String key) {
    final selected = _logCategoryFilter == key;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        selectedColor: _emerald,
        labelStyle: TextStyle(
          color: selected ? Colors.white : _dairySlate,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        onSelected: (_) => setState(() => _logCategoryFilter = key),
      ),
    );
  }

  Widget _buildHousesView() {
    final q = _houseSearchQuery.trim().toLowerCase();
    final filtered = _houses.where((h) {
      return q.isEmpty ||
          h.code.toLowerCase().contains(q) ||
          h.doorNo.toLowerCase().contains(q) ||
          h.name.toLowerCase().contains(q) ||
          h.phone.toLowerCase().contains(q) ||
          h.routeAddress.toLowerCase().contains(q) ||
          h.googleMapUrl.toLowerCase().contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 96),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Customer Houses',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: _dairySlate,
                ),
              ),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: _emerald),
              onPressed: () => _openAddOrEditHouseDialog(),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add House'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _houseSearchCtrl,
          onChanged: (v) => setState(() => _houseSearchQuery = v),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: Colors.white,
            hintText: 'Search by door, code, name, phone, route...',
            prefixIcon: const Icon(Icons.search, size: 19),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _warmBorder),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (_houses.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: _milkCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _warmBorder),
            ),
            child: Column(
              children: [
                const _CowMilkBadge(size: 56),
                const SizedBox(height: 12),
                const Text(
                  'Your House Directory is Empty',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _dairySlate,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tap "Add House" to enter customer details, daily liters, and individual Google Maps location.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: _emerald),
                  onPressed: () => _openAddOrEditHouseDialog(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add House'),
                ),
              ],
            ),
          )
        else
          ...filtered.map((h) {
            final houseLocUrl = _googleMapsUrlForHouse(h);
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _milkCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _warmBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => _openPersonProfileDialog(h),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 9,
                                height: 9,
                                decoration: BoxDecoration(
                                  color: _dotColorForHouse(h),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '${h.code} · Door ${h.doorNo} — ${h.name}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: _dairySlate,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (h.routeAddress.trim().isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              'Route: ${h.routeAddress}',
                              style: const TextStyle(
                                  fontSize: 11, color: Color(0xFF334155)),
                            ),
                          ],
                          const SizedBox(height: 4),
                          Text(
                            'Rate: ₹${h.ratePerLiter.toStringAsFixed(0)}/L · M:${_fmtL(h.defaultMorningL)}L E:${_fmtL(h.defaultEveningL)}L N:${_fmtL(h.defaultNightL)}L',
                            style: const TextStyle(
                                fontSize: 12, color: Color(0xFF475569)),
                          ),
                          if (h.activePlan != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Plan: ${h.activePlan!.label} (${_formatShortDate(h.activePlan!.fromDate)}–${_formatShortDate(h.activePlan!.toDate)})',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: _emerald,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Google Location · $houseLocUrl',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _openRouteInGoogleMap(h),
                    icon: const Icon(Icons.location_on, color: Color(0xFF0284C7)),
                  ),
                  IconButton(
                    tooltip: 'Custom Plan & Profile',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _openPersonProfileDialog(h),
                    icon: const Icon(Icons.event_note_outlined, color: _emerald),
                  ),
                  IconButton(
                    tooltip: 'Edit House',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _openAddOrEditHouseDialog(existing: h),
                    icon: const Icon(Icons.edit_outlined, color: _dairySlate),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildBillingView() {
    final daysInMonth =
        DateTime(_selectedDate.year, _selectedDate.month + 1, 0).day;
    double routeTotalLiters = 0.0;
    double routeTotalAmount = 0.0;

    final rows = _houses.map((h) {
      double mL = 0.0;
      double eL = 0.0;
      double nL = 0.0;
      for (int d = 1; d <= daysInMonth; d++) {
        final rec = _effectiveRecordFor(
          h,
          DateTime(_selectedDate.year, _selectedDate.month, d),
        );
        if (rec.morning.status == SlotStatus.delivered) {
          mL += rec.morning.liters;
        }
        if (rec.evening.status == SlotStatus.delivered) {
          eL += rec.evening.liters;
        }
        if (rec.night.status == SlotStatus.delivered) {
          nL += rec.night.liters;
        }
      }
      final totalLiters = mL + eL + nL;
      final amount = totalLiters * h.ratePerLiter;
      routeTotalLiters += totalLiters;
      routeTotalAmount += amount;

      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _milkCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _warmBorder),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${h.code} · Door ${h.doorNo} (${h.name})',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: _dairySlate,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'M: ${_fmtL(mL)}L · E: ${_fmtL(eL)}L · N: ${_fmtL(nL)}L | ${_fmtL(totalLiters)}L @ ₹${h.ratePerLiter.toStringAsFixed(0)}/L',
                    style:
                        const TextStyle(fontSize: 12, color: Color(0xFF475569)),
                  ),
                ],
              ),
            ),
            Text(
              '₹${amount.toStringAsFixed(0)}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: _emerald,
              ),
            ),
          ],
        ),
      );
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 96),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _milkCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _warmBorder, width: 1.4),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Billing · ${_monthName(_selectedDate.month)} ${_selectedDate.year}',
                      style: const TextStyle(
                        color: _dairySlate,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Delivered: ${_fmtL(routeTotalLiters)}L · Owner: $_ownerLoginId',
                      style: const TextStyle(
                          color: Color(0xFF64748B), fontSize: 12),
                    ),
                  ],
                ),
              ),
              Text(
                '₹${routeTotalAmount.toStringAsFixed(0)}',
                style: const TextStyle(
                  color: _emerald,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (rows.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: _milkCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _warmBorder),
            ),
            child: const Center(
              child: Text(
                'No house entries yet for monthly billing.',
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),
            ),
          )
        else
          ...rows,
      ],
    );
  }

  String _fmtL(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  String _slotLabel(SlotType s) {
    switch (s) {
      case SlotType.morning:
        return 'Morning';
      case SlotType.evening:
        return 'Evening';
      case SlotType.night:
        return 'Night';
    }
  }

  String _statusLabel(SlotStatus s) {
    switch (s) {
      case SlotStatus.none:
        return '—';
      case SlotStatus.pending:
        return 'Pending';
      case SlotStatus.delivered:
        return 'Delivered';
      case SlotStatus.noMilk:
        return 'No Milk';
      case SlotStatus.missed:
        return 'Missed';
    }
  }

  String _monthName(int m) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return months[(m - 1).clamp(0, 11)];
  }

  String _formatShortDate(DateTime d) => '${d.day} ${_monthName(d.month)}';

  String _formatFullDate(DateTime d) {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final wd = weekdays[(d.weekday - 1).clamp(0, 6)];
    return '$wd, ${d.day} ${_monthName(d.month)}, ${d.year}';
  }
>>>>>>> c99dfdd (Initial MilkWay Flutter project)
}