import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:task2/models/chat_message.dart';
import 'package:task2/providers/auth_provider.dart';
import 'package:task2/providers/chat_provider.dart';

class ChatPage extends StatefulWidget {
  final String peerId;
  final String peerAvatar;
  final String peerNickname;

  const ChatPage({
    super.key,
    required this.peerId,
    required this.peerAvatar,
    required this.peerNickname,
  });

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  late String currentUserId;
  String groupChatId = "";
  final TextEditingController textEditingController = TextEditingController();

  @override
  void initState() {
    super.initState();
    readLocal();
  }

  void readLocal() {
    currentUserId = context.read<AppAuthProvider>().getUserFirebaseId() ?? "";
    if (currentUserId.compareTo(widget.peerId) > 0) {
      groupChatId = '$currentUserId-${widget.peerId}';
    } else {
      groupChatId = '${widget.peerId}-$currentUserId';
    }
  }

  void onSendMessage(String content, int type) {
    if (content.trim().isNotEmpty) {
      textEditingController.clear();
      context.read<ChatProvider>().sendMessage(
            content,
            type,
            groupChatId,
            currentUserId,
            widget.peerId,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.peerNickname)),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: context.read<ChatProvider>().getChatStream(groupChatId, 20),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                return ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemBuilder: (context, index) {
                    ChatMessage message = ChatMessage.fromDocument(snapshot.data!.docs[index]);
                    bool isMe = message.idFrom == currentUserId;
                    return Container(
                      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        margin: const EdgeInsets.symmetric(vertical: 5),
                        decoration: BoxDecoration(
                          color: isMe ? Colors.blue[100] : Colors.grey[200],
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(message.content),
                      ),
                    );
                  },
                  itemCount: snapshot.data!.docs.length,
                  reverse: true,
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: textEditingController,
                    decoration: const InputDecoration(hintText: "Type a message..."),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: () => onSendMessage(textEditingController.text, TypeMessage.text),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}
