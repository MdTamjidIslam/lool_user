import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:io';

class WebSocketChatScreen extends StatefulWidget {
  final String guestId;
  final String username;

  const WebSocketChatScreen({
    required this.guestId,
    required this.username,
    Key? key,
  }) : super(key: key);
  @override
  _WebSocketChatScreenState createState() => _WebSocketChatScreenState();
}

class _WebSocketChatScreenState extends State<WebSocketChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  late WebSocketChannel _channel;
  final List<Map<String, dynamic>> _messages = [];
  final ImagePicker _picker = ImagePicker();
  // final String _fixedSenderId = '80eaecc6-f4e8-40c7-b731-aeb378956d57';
  final String _fixedSenderId = 'd546353f-5e3d-400c-b964-dbe36fe8fa6a';
  final ScrollController _scrollController = ScrollController();


  @override
  void initState() {
    super.initState();
    _connectWebSocket();
    _fetchInitialMessages();
  }

  Future<void> _fetchInitialMessages() async {
    try {
     // final response = await http.get(Uri.parse('http://156.245.198.71:8000/messages'));
      final response = await http.get(Uri.parse('http://192.168.0.202:5200/messages/all'));
      if (response.statusCode == 200|| response.statusCode == 201) {
        final List<dynamic> messages = jsonDecode(response.body);
        setState(() {
          //  _messages.addAll(messages.map((msg) => msg as Map<String, dynamic>));
          _messages.addAll(messages.map((msg) => msg as Map<String, dynamic>));
          // _messages.addAll(messages.reversed.map((msg) => msg as Map<String, dynamic>));
        });

        _scrollToBottom();
      }
    } catch (error) {
      print('Failed to fetch initial messages: $error');
    }
  }

  void _connectWebSocket() {
    _channel = WebSocketChannel.connect(
   //   Uri.parse('ws://156.245.198.71:8000/ws/chat'),
      Uri.parse('ws://192.168.0.202:5200/ws/chat'),
    );

    _channel.stream.listen((message) {
      try {
        if (message is String) {
          final decoded = jsonDecode(message);
          setState(() {
            _messages.add(decoded);
          });
          _scrollToBottom();
        } else if (message is Uint8List) {
          // Handle binary image data
          setState(() {
            _messages.last['image_data'] = base64Encode(message);
          });
          _scrollToBottom();
        }
      } catch (e) {
        print('Error decoding message: $e');
      }
    }, onError: (error) {
      print('WebSocket error: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Connection error: $error')),
      );
    });
  }

  void _sendTextMessage() {
    if (_messageController.text.isEmpty) return;

    final message = {
      'sender_id': widget.guestId,  // Using the guestId from widget
      'content': _messageController.text,
      'is_guest': true,
      // 'timestamp': DateTime.now().toIso8601String(),
    };

    try {
      _channel.sink.add(jsonEncode(message));
      _messageController.clear();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send message')),
      );
    }
  }
  Future<void> _sendImage() async {
    final XFile? file = await _picker.pickImage(source: ImageSource.gallery);
    if (file == null) return;

    final bytes = await file.readAsBytes();
    final base64Image = base64Encode(bytes);

    _channel.sink.add(jsonEncode({
      'sender_id': widget.guestId,
      'type': 'mixed',  // Indicates mixed content type
      'content': 'Check this image',  // Optional text message
      'image_base64': base64Image,  // Base64 encoded image
      'is_guest': true,
      // 'timestamp': DateTime.now().toIso8601String(),
    }));
  }


  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Widget _buildMessage(Map<String, dynamic> message) {
    final bool isMe = message['sender_id'] == widget.guestId;

    return Container(
      margin: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isMe)
            CircleAvatar(
              child: Text(message['sender_id']?.substring(0, 1) ?? '?'),
              backgroundColor: Colors.blue,
            ),
          SizedBox(width: 8),
          Flexible(
            child: Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isMe ? Colors.blue[100] : Colors.grey[200],
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                  bottomLeft: isMe ? Radius.circular(12) : Radius.circular(0),
                  bottomRight: isMe ? Radius.circular(0) : Radius.circular(12),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isMe)
                    Text(
                      'User ${message['sender_id']?.substring(0, 8)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: Colors.blue,
                      ),
                    ),
                  if (message['content'] != null)
                    Text(message['content']),
                  if (message['image_base64'] != null)
                    Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Image.memory(
                        base64Decode(message['image_base64']),
                        width: 200,
                        height: 200,
                        fit: BoxFit.cover,
                      ),
                    ),
                  SizedBox(height: 4),
                  Text(
                    _formatTimestamp(message['timestamp']),
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 10,
                    ),
                  ),

                ],
              ),
            ),
          ),
          if (isMe)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: CircleAvatar(
                backgroundColor: Colors.greenAccent,
                child: Icon(Icons.person, size: 16, color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }

  String _formatTimestamp(String? timestamp) {
    if (timestamp == null) return '';
    try {
      final dateTime = DateTime.parse(timestamp);
      return '${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return '';
    }
  }
  int _countUniqueSenders() {
    // সব sender_id সংগ্রহ করুন
    final allSenderIds = _messages.map((msg) => msg['sender_id']).toList();

    // ইউনিক sender_id পেতে Set ব্যবহার করুন
    final uniqueSenderIds = allSenderIds.toSet();

    return uniqueSenderIds.length;
  }

  int _countUniqueSenders2() {
    Set<String> uniqueSenders = {};

    for (var msg in _messages) {
      String sender = msg['sender_name'].toString();
      uniqueSenders.add(sender);
    }


    return uniqueSenders.length;
  }

  @override
  Widget build(BuildContext context) {
    return  Scaffold(
      body: Align(
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(height: 30,),
            Container(
              height: 70,
              width: 650,
              color:Color(0XFF13C9CB) ,
              child: Column(
                children: [
                  Center(child: Text('Chat App')),
                  Text(
                    'Total Images: ${_messages.where((msg) => msg['image_base64'] != null).length}',
                    style: TextStyle(color: Colors.blue),
                  ),
                  Text(
                    ' Total Users ${_countUniqueSenders2()}',
                    style: TextStyle(color: Colors.blue),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Card(
                margin: EdgeInsets.zero,
                color: Color(0XFFFFFFFF),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.zero, // কোন round না
                ),
                elevation: 5,
                child: Container(
                  width: 650,
                  child: ListView.builder(
                    controller: _scrollController,
                    reverse: false, // এখানে false রাখা হয়েছে
                    padding: EdgeInsets.all(16),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      return _buildMessage(_messages[index]);
                    },
                  ),
                ),
              ),
            ),
            Container(

              width: 650,
              // padding: EdgeInsets.symmetric(horizontal: 8, vertical: 0),
              decoration: BoxDecoration(
                color: Color(0XFFFFFFFF),
                border: Border(top: BorderSide(color: Colors.grey[300]!)),
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.image),
                    onPressed: _sendImage,
                  ),
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        border: InputBorder.none,
                      ),
                      onSubmitted: (_) => _sendTextMessage(),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.send),
                    onPressed: _sendTextMessage,
                  ),
                ],
              ),
            ),
            SizedBox(height: 20,),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _channel.sink.close();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}

//
// import 'dart:convert';
// import 'dart:typed_data';
// import 'package:flutter/material.dart';
// import 'package:web_socket_channel/web_socket_channel.dart';
// import 'package:image_picker/image_picker.dart';
// import 'package:http/http.dart' as http;
//
// class WebSocketChatScreen extends StatefulWidget {
//   final String guestId;
//   final String username;
//
//   const WebSocketChatScreen({
//     required this.guestId,
//     required this.username,
//     Key? key,
//   }) : super(key: key);
//
//   @override
//   _WebSocketChatScreenState createState() => _WebSocketChatScreenState();
// }
//
// class _WebSocketChatScreenState extends State<WebSocketChatScreen> {
//   final TextEditingController _messageController = TextEditingController();
//   late WebSocketChannel _channel;
//   final List<Map<String, dynamic>> _messages = [];
//   final ImagePicker _picker = ImagePicker();
//   final ScrollController _scrollController = ScrollController();
//
//   @override
//   void initState() {
//     super.initState();
//     _connectWebSocket();
//     _fetchInitialMessages();
//   }
//
//   Future<void> _fetchInitialMessages() async {
//     try {
//       final response = await http.get(Uri.parse('http://156.245.198.71:8000/messages'));
//       if (response.statusCode == 200) {
//         final List<dynamic> messages = jsonDecode(response.body);
//         setState(() {
//           _messages.addAll(messages.reversed.map((msg) => msg as Map<String, dynamic>));
//         });
//         _scrollToBottom();
//       }
//     } catch (error) {
//       print('Failed to fetch initial messages: $error');
//     }
//   }
//
//   void _connectWebSocket() {
//     _channel = WebSocketChannel.connect(
//       Uri.parse('ws://192.168.0.202:5200/ws/chat'),
//     );
//
//     _channel.stream.listen((message) {
//       try {
//         if (message is String) {
//           final decoded = jsonDecode(message);
//           setState(() {
//             _messages.add(decoded);
//           });
//           _scrollToBottom();
//         } else if (message is Uint8List) {
//           setState(() {
//             _messages.last['image_data'] = base64Encode(message);
//           });
//           _scrollToBottom();
//         }
//       } catch (e) {
//         print('Error decoding message: $e');
//       }
//     }, onError: (error) {
//       print('WebSocket error: $error');
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('Connection error: $error')),
//       );
//     });
//   }
//
//   void _sendTextMessage() {
//     if (_messageController.text.isEmpty) return;
//
//     final message = {
//       'sender_id': widget.guestId,  // Using the guestId from widget
//       'content': _messageController.text,
//       'is_guest': true,
//       // 'timestamp': DateTime.now().toIso8601String(),
//     };
//
//     try {
//       _channel.sink.add(jsonEncode(message));
//       _messageController.clear();
//     } catch (e) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('Failed to send message')),
//       );
//     }
//   }
//
//   Future<void> _sendImage() async {
//     final XFile? file = await _picker.pickImage(source: ImageSource.gallery);
//     if (file == null) return;
//
//     try {
//       final bytes = await file.readAsBytes();
//       final fileExtension = file.path.split('.').last.toLowerCase();
//
//       // Send metadata
//       _channel.sink.add(jsonEncode({
//         'sender_id': widget.guestId,  // Using the guestId from widget
//         'is_guest': true,
//         'type': 'image_metadata',
//         'image_metadata': {
//           'filename': file.name,
//           'size': bytes.length,
//           'extension': fileExtension,
//         },
//         'timestamp': DateTime.now().toIso8601String(),
//       }));
//
//       // Send binary data
//       _channel.sink.add(bytes);
//     } catch (e) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('Failed to send image')),
//       );
//     }
//   }
//
//   void _scrollToBottom() {
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       if (_scrollController.hasClients) {
//         _scrollController.animateTo(
//           _scrollController.position.maxScrollExtent,
//           duration: Duration(milliseconds: 300),
//           curve: Curves.easeOut,
//         );
//       }
//     });
//   }
//
//   Widget _buildMessage(Map<String, dynamic> message) {
//     final bool isMe = message['sender_id'] == widget.guestId;
//     final bool isImage = message['image_data'] != null || message['type'] == 'image_metadata';
//
//     return Container(
//       margin: EdgeInsets.symmetric(vertical: 8),
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.end,
//         mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
//         children: [
//           if (!isMe)
//             CircleAvatar(
//               child: Text(message['sender_id']?.substring(0, 1) ?? '?'),
//               backgroundColor: Colors.blue,
//             ),
//           SizedBox(width: 8),
//           Flexible(
//             child: Container(
//               padding: EdgeInsets.all(12),
//               decoration: BoxDecoration(
//                 color: isMe ? Colors.blue[100] : Colors.grey[200],
//                 borderRadius: BorderRadius.only(
//                   topLeft: Radius.circular(12),
//                   topRight: Radius.circular(12),
//                   bottomLeft: isMe ? Radius.circular(12) : Radius.circular(0),
//                   bottomRight: isMe ? Radius.circular(0) : Radius.circular(12),
//                 ),
//               ),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   if (!isMe)
//                     Text(
//                       message['is_guest'] == true
//                           ? 'Guest ${message['sender_id']?.substring(0, 8)}'
//                           : 'User ${message['sender_id']?.substring(0, 8)}',
//                       style: TextStyle(
//                         fontWeight: FontWeight.bold,
//                         fontSize: 12,
//                         color: Colors.blue,
//                       ),
//                     ),
//                   if (isImage && message['image_data'] != null)
//                     Padding(
//                       padding: EdgeInsets.only(top: 8),
//                       child: Image.memory(
//                         base64Decode(message['image_data']),
//                         width: 200,
//                         height: 200,
//                         fit: BoxFit.cover,
//                       ),
//                     )
//                   else if (message['content'] != null)
//                     Text(message['content']),
//                   SizedBox(height: 4),
//                   Text(
//                     _formatTimestamp(message['timestamp']),
//                     style: TextStyle(
//                       color: Colors.grey,
//                       fontSize: 10,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//           if (isMe)
//             Padding(
//               padding: const EdgeInsets.only(left: 8),
//               child: CircleAvatar(
//                 backgroundColor: Colors.greenAccent,
//                 child: Icon(Icons.person, size: 16, color: Colors.white),
//               ),
//             ),
//         ],
//       ),
//     );
//   }
//
//   String _formatTimestamp(String? timestamp) {
//     if (timestamp == null) return '';
//     try {
//       final dateTime = DateTime.parse(timestamp);
//       return '${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
//     } catch (e) {
//       return '';
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: Align(
//         alignment: Alignment.center,
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             SizedBox(height: 30),
//             Container(
//               height: 70,
//               width: 650,
//               color: Color(0XFF13C9CB),
//               child: Center(
//                 child: Text(
//                   'Chat App',
//                   style: TextStyle(
//                     color: Colors.white,
//                     fontSize: 24,
//                     fontWeight: FontWeight.bold,
//                   ),
//                 ),
//               ),
//             ),
//             Expanded(
//               child: Card(
//                 margin: EdgeInsets.zero,
//                 color: Color(0XFFFFFFFF),
//                 shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.zero,
//                 ),
//                 elevation: 5,
//                 child: Container(
//                   width: 650,
//                   child: ListView.builder(
//                     controller: _scrollController,
//                     padding: EdgeInsets.all(16),
//                     itemCount: _messages.length,
//                     itemBuilder: (context, index) {
//                       return _buildMessage(_messages[index]);
//                     },
//                   ),
//                 ),
//               ),
//             ),
//             Container(
//               width: 650,
//               decoration: BoxDecoration(
//                 color: Color(0XFFFFFFFF),
//                 border: Border(top: BorderSide(color: Colors.grey[300]!)),
//               ),
//               child: Row(
//                 children: [
//                   IconButton(
//                     icon: Icon(Icons.image, color: Colors.blue),
//                     onPressed: _sendImage,
//                   ),
//                   Expanded(
//                     child: TextField(
//                       controller: _messageController,
//                       decoration: InputDecoration(
//                         hintText: 'Type a message...',
//                         border: InputBorder.none,
//                         contentPadding: EdgeInsets.symmetric(horizontal: 16),
//                       ),
//                       onSubmitted: (_) => _sendTextMessage(),
//                     ),
//                   ),
//                   IconButton(
//                     icon: Icon(Icons.send, color: Colors.blue),
//                     onPressed: _sendTextMessage,
//                   ),
//                 ],
//               ),
//             ),
//             SizedBox(height: 20),
//           ],
//         ),
//       ),
//     );
//   }
//
//   @override
//   void dispose() {
//     _channel.sink.close();
//     _messageController.dispose();
//     _scrollController.dispose();
//     super.dispose();
//   }
// }
