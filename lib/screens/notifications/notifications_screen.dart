import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/notification_service.dart';
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _State();
}
class _State extends State<NotificationsScreen> {
  String _f = 'all';
  @override
  Widget build(BuildContext context) {
    final svc = context.watch<NotificationService>();
    const kP = Color(0xFF1B3C53);
    final list = _f=='all' ? svc.all : _f=='unread' ? svc.all.where((n)=>!n.isRead).toList() : svc.all.where((n)=>n.type==_f).toList();
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(backgroundColor: kP, foregroundColor: Colors.white, elevation: 0,
        title: Row(children: [
          const Text('Notifications', style: TextStyle(fontWeight: FontWeight.bold)),
          if (svc.unreadCount > 0) ...[const SizedBox(width:8), Container(padding: const EdgeInsets.symmetric(horizontal:8,vertical:2), decoration: BoxDecoration(color:Colors.red, borderRadius:BorderRadius.circular(12)), child: Text('${svc.unreadCount}', style: const TextStyle(color:Colors.white,fontSize:11,fontWeight:FontWeight.bold)))],
        ]),
        actions: [if (svc.unreadCount>0) TextButton(onPressed: svc.markAllRead, child: const Text('Tout lire', style: TextStyle(color:Colors.white70,fontSize:12)))]),
      body: Column(children: [
        Container(color: kP, padding: const EdgeInsets.fromLTRB(16,0,16,12),
          child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
            _chip('all','Tous',svc), _chip('unread','Non lus',svc), _chip('reservation','Reservations',svc), _chip('promo','Promos',svc), _chip('loyalty','Fidelite',svc),
          ]))),
        Expanded(child: list.isEmpty
          ? Center(child: Column(mainAxisSize:MainAxisSize.min, children:[Icon(Icons.notifications_off_outlined,size:60,color:Colors.grey.shade400),const SizedBox(height:12),Text('Aucune notification',style:TextStyle(color:Colors.grey.shade500))]))
          : ListView.builder(padding:const EdgeInsets.all(14), itemCount:list.length, itemBuilder:(ctx,i){
              final n = list[i];
              return Container(
                margin: const EdgeInsets.only(bottom:10),
                child: GestureDetector(
                  onTap: () => svc.markRead(n.id),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color:Colors.white, borderRadius:BorderRadius.circular(14),
                      border: n.isRead ? null : Border.all(color:svc.colorForType(n.type).withValues(alpha:0.4),width:1.5),
                      boxShadow:[BoxShadow(color:Colors.black.withValues(alpha:0.05),blurRadius:6)]),
                    child: Row(crossAxisAlignment:CrossAxisAlignment.start, children:[
                      Container(width:44,height:44, decoration:BoxDecoration(color:svc.colorForType(n.type).withValues(alpha:0.12),borderRadius:BorderRadius.circular(12)), child:Icon(svc.iconForType(n.type),color:svc.colorForType(n.type),size:22)),
                      const SizedBox(width:12),
                      Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                        Row(children:[Expanded(child:Text(n.title,style:TextStyle(fontWeight:n.isRead?FontWeight.normal:FontWeight.bold,fontSize:13))),if(!n.isRead)Container(width:8,height:8,decoration:BoxDecoration(color:svc.colorForType(n.type),shape:BoxShape.circle))]),
                        const SizedBox(height:4),
                        Text(n.body,style:TextStyle(color:Colors.grey.shade500,fontSize:12),maxLines:2,overflow:TextOverflow.ellipsis),
                        const SizedBox(height:4),
                        Text(_fmt(n.createdAt),style:TextStyle(color:Colors.grey.shade400,fontSize:10)),
                      ])),
                    ]))));
            })),
      ]));
  }
  Widget _chip(String val,String label,NotificationService svc){
    final sel=_f==val;
    final count=val=='unread'?svc.unreadCount:val=='all'?svc.all.length:svc.all.where((n)=>n.type==val).length;
    return GestureDetector(onTap:()=>setState(()=>_f=val),
      child:Container(margin:const EdgeInsets.only(right:8),padding:const EdgeInsets.symmetric(horizontal:12,vertical:6),
        decoration:BoxDecoration(color:sel?Colors.white:Colors.white.withValues(alpha:0.15),borderRadius:BorderRadius.circular(20)),
        child:Row(mainAxisSize:MainAxisSize.min,children:[
          Text(label,style:TextStyle(color:sel?const Color(0xFF1B3C53):Colors.white,fontSize:12,fontWeight:sel?FontWeight.bold:FontWeight.normal)),
          if(count>0)...[const SizedBox(width:4),Container(padding:const EdgeInsets.symmetric(horizontal:5,vertical:1),decoration:BoxDecoration(color:sel?const Color(0xFF1B3C53):Colors.white.withValues(alpha:0.3),borderRadius:BorderRadius.circular(8)),child:Text('$count',style:const TextStyle(color:Colors.white,fontSize:10)))],
        ])));
  }
  String _fmt(DateTime dt){final d=DateTime.now().difference(dt);if(d.inMinutes<60)return 'Il y a ${d.inMinutes} min';if(d.inHours<24)return 'Il y a ${d.inHours}h';return 'Il y a ${d.inDays} jour(s)';}
}




