

import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:ish_ahh_lol_user/web_socked.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:http/http.dart' as http;
import 'dart:html' as html; // এই ইম্পোর্টটি যোগ করুন
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class EntertainmentPage extends StatefulWidget {
  const EntertainmentPage({Key? key}) : super(key: key);

  @override
  State<EntertainmentPage> createState() => _EntertainmentPageState();
}

class _EntertainmentPageState extends State<EntertainmentPage> {
  late Timer _timer;
  String _currentDateTime = '';
  final PageController _pageController = PageController();

  // List<String> items = [
  //   '关于com的代码',
  //   'wwwcom填空题',
  //   '探花',
  //   '刘玥',

  //   '迅雷迅雷',
  //   '免费观看',
  //   '夸克',


  //   '网站',
  //   '米胡桃',
  //   '偷偷进来',
  //   '聊天软件',
  //   '免费软件',
  //   '绯红小猫道具战神',
  //   '免费资源',
  //   '软件推荐',
  //   '懂得都懂',
  //   '影视福利网站',
  //   'wwwcom填空题',
  //   '糖心vlog',
  //   '玩偶姐姐',
  //   '探花',
  //   '浏览器',
  //   '米娜学姐',
  //   '男生资源库',
  //   '浏览器网址代码',
  //   '网止链接',
  //   '软件库',
  //   '无限制',
  //   '看篇网址链接',
  //   '麻豆',
  //   '网盘',
  //   '原神同人',
  //   '聊天软件',
  //   '夸克',
  // ];
  // int _currentIndex = 0;
  // String _currentItem = '';
  // bool _showAllItems = false;
  // List<String> _shownItems = [];
  // final FocusNode _focusNode = FocusNode();

  List<String> items = [];
  bool _isLoading = true;
  String _errorMessage = '';

  int _currentIndex = 0;
  String _currentItem = '';
  bool _showAllItems = false;
  List<String> _shownItems = [];
  final FocusNode _focusNode = FocusNode();

  int _currentSetIndex = 0;

  // Chat related variables
  late WebSocketChannel _channel;
  bool _isChatOpen = false;
  final TextEditingController _messageController = TextEditingController();
  final List<Map<String, String>> _messages = [];
  final ScrollController _chatScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _updateDateTime();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _updateDateTime();
    });
    _focusNode.requestFocus();
    _fetchData();
    _paragraph2();
    //
    // _shuffleItems();
    // _updateCurrentItem();

    // ওয়েবের জন্য F5 ইভেন্ট লিসেনার যোগ করুন
    if (kIsWeb) {
      html.window.addEventListener('flutter_keydown_f5', (e) {
        _changeItemSet();
      });
    }


  }


  Map<String, dynamic>? _responseData;
  String? _displayText;

  Future<void> _paragraph2() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
      _responseData = null;
      _displayText = null;
    });

    try {
      final response = await http.get(
        Uri.parse('http://156.245.198.71:5080/api/unique-string?key=my_unique_key'),
      );

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        if (jsonData['success'] == true) {
          setState(() {
            _responseData = jsonData['data'];
            _displayText = _responseData?['text']?.toString() ?? 'No text available';
            _isLoading = false;
          });
        } else {
          throw Exception('Failed to load data: ${jsonData['message']}');
        }
      } else {
        throw Exception('Failed to load data: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Error: ${e.toString()}';
      });
    }
  }



  Future<void> _fetchData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final response = await http.get(Uri.parse('http://156.245.198.71:5080/api/sentences'));

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        if (jsonData['success'] == true) {
          List<dynamic> data = jsonData['data'];
          setState(() {
            items = data.map((item) => item['text'].toString()).toList();
            _isLoading = false;
            _shuffleItems();
          });
        } else {
          throw Exception('Failed to load data: ${jsonData['message']}');
        }
      } else {
        throw Exception('Failed to load data: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Error: ${e.toString()}';
      });
    }
  }


  void _shuffleItems() {
    setState(() {
      items.shuffle(Random());
      _currentIndex = 0;
      _showAllItems = false;
      _shownItems.clear();
      _updateCurrentItem();
    });
  }

  void _showNextItem() {
    setState(() {
      if (!_showAllItems) {
        // Add current item to shown items list
        if (!_shownItems.contains(items[_currentIndex])) {
          _shownItems.add(items[_currentIndex]);
        }

        // Check if all items have been shown
        if (_shownItems.length == items.length) {
          _showAllItems = true;
          _currentIndex = 0; // Reset to first item
        } else {
          // Move to next item (may skip already shown items)
          _currentIndex = (_currentIndex + 1) % items.length;
          while (_shownItems.contains(items[_currentIndex])) {
            _currentIndex = (_currentIndex + 1) % items.length;
          }
        }
      } else {
        // In repeat mode, just go to next item
        _currentIndex = (_currentIndex + 1) % items.length;
      }

      _updateCurrentItem();
    });
  }

  void _updateCurrentItem() {
    _currentItem = items[_currentIndex];
  }


  @override
  void dispose() {
    _timer.cancel();
    _pageController.dispose();
    _channel.sink.close();
    _focusNode.dispose();
    _messageController.dispose();
    _chatScrollController.dispose();
    super.dispose();
    _focusNode.dispose();
  }

  void _changeItemSet() {
    setState(() {
      // _currentSetIndex = (_currentSetIndex + 1) % _allItemSets.length;
      _currentIndex = 0;
    });
  }

  void _handleKeyEvent(RawKeyEvent event) {
    if (event is RawKeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.f5) {
        _shuffleItems();
      }
    }
    // if (event is RawKeyDownEvent && event.logicalKey == LogicalKeyboardKey.f5) {
    //   // ওয়েব ছাড়া অন্য প্ল্যাটফর্মের জন্য
    //   if (!kIsWeb) {
    //     _changeItemSet();
    //     _updateCurrentItem();
    //   }
    // }
  }

  void _updateDateTime() {
    final now = DateTime.now();
    setState(() {
      _currentDateTime = '${now.year}年${now.month}月${now.day}日 '
          '${_formatTime(now.hour)}:${_formatTime(now.minute)}:${_formatTime(now.second)} '
          '${_getWeekday(now.weekday)}';
    });
  }

  String _formatTime(int time) => time.toString().padLeft(2, '0');

  String _getWeekday(int weekday) {
    const weekdays = ['星期一', '星期二', '星期三', '星期四', '星期五', '星期六', '星期日'];
    return weekdays[weekday - 1];
  }
  final AuthService _authService = AuthService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RawKeyboardListener(
        focusNode: _focusNode,
        onKey: _handleKeyEvent,
        child: Stack(
          children: [
            SingleChildScrollView(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        '快手抖音评论成功免费送永久会员',
                        style: TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
                            fontSize: 16
                        ),
                      ),
                      Text(
                        _currentDateTime,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        width: MediaQuery.of(context).size.width,
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: Colors.black,
                            width: 1.0,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.only(left: 15, bottom: 20, top: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Text('快手/抖音 ', style: TextStyle(color: Color(0XFF000000), fontSize: 17, fontWeight: FontWeight.bold)),
                                  const Text(' 评论 3个作品 ', style: TextStyle(color: Color(0XFFFF00FF), fontSize: 17, fontWeight: FontWeight.bold)),
                                  const Text('免费领取永久会员。', style: TextStyle(color: Color(0XFF000000), fontSize: 17, fontWeight: FontWeight.bold)),
                                ],
                              ),
                              const Text('1分钟完成即可', style: TextStyle(color: Color(0XFFFF0000), fontSize: 18, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 5),
                              const Text('第一步：', style: TextStyle(color: Color(0XFFFF0000), fontSize: 17)),
                              const SizedBox(height: 5),
                              const Text('随便复制一条下面👇👇 蓝色字体内容，或者全部复制👇👇', style: TextStyle(color: Color(0XFF63D763), fontSize: 15, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 12),

                              _isLoading
                                  ? CircularProgressIndicator()
                                  : _errorMessage.isNotEmpty
                                  ? Text(_errorMessage)
                                  : _displayText != null
                                  ? Column(
                                children: [
                                  SelectableText(
                                    _displayText!,
                                    //'拿去用。pef.lol  \n 送你了跟我用一样的nef.lol\n @大人喜欢看的作品dhn.lol\n 棒棒哒 dhn.lol\n dhn.lol\n nef.lol\n pef.lol',
                                    style: TextStyle(
                                      color: Color(0XFF0043FF),
                                      fontSize: 17,
                                    ),
                                  ),

                                ],
                              )
                                  : Text('No data available'),

                              //const SelectableText('拿去用。pef.lol  \n 送你了跟我用一样的nef.lol\n @大人喜欢看的作品dhn.lol\n 棒棒哒 dhn.lol\n dhn.lol\n nef.lol\n pef.lol', style: TextStyle(color: Color(0XFF0043FF), fontSize: 17)),
                              const SizedBox(height: 15),
                              const Text('(按照操作百分之一百拿到免费会员顺手点个赞)', style: TextStyle(color: Color(0XFFFF0000), fontSize: 16, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 10),
                              const Text('第二步: ', style: TextStyle(color: Color(0XFFFF0000), fontSize: 16, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 15),
                              Row(
                                children: [
                                  const Text('去 ', style: TextStyle(color: Color(0XFF63D763), fontSize: 18)),
                                  const Text('快手', style: TextStyle(color: Color(0XFFFF00FF), fontSize: 17, fontWeight: FontWeight.bold)),
                                  const Text('➡️'),
                                  const Text('抖音', style: TextStyle(color: Color(0XFFFF00FF), fontSize: 17, fontWeight: FontWeight.bold)),
                                  const Text('➡️'),
                                  const Text('哔哩哔哩', style: TextStyle(color: Color(0XFFFF00FF), fontSize: 17, fontWeight: FontWeight.bold)),
                                  const Text('➡️'),
                                  const Text('小红书 ', style: TextStyle(color: Color(0XFFFF00FF), fontSize: 17, fontWeight: FontWeight.bold)),
                                  const Text('搜索下面关键词', style: TextStyle(color: Color(0XFF63D763), fontSize: 17, fontWeight: FontWeight.bold)),
                                ],
                              ),
                              Padding(
                                padding: const EdgeInsets.only(left: 80),
                                child: const Text('↓↓↓↓↓↓', style: TextStyle(color: Color(0XFF63D763))),
                              ),
                              const SizedBox(height: 10),
                              Center(
                                child: SizedBox(
                                  height: 50,
                                  width: 200,
                                  child: Center(
                                    child: GestureDetector(
                                      onTap: () {
                                        // Clipboard.setData(ClipboardData(text: _currentItems[index]));
                                        // ScaffoldMessenger.of(context).showSnackBar(
                                        //   SnackBar(content: Text('Copied to clipboard')),
                                        // );
                                      },
                                      child: SelectableText(
                                        _currentItem,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          color: Color(0XFFFF00FF),
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),

                                ),
                              ),
                              const SizedBox(height: 10),
                              Padding(
                                padding: const EdgeInsets.only(left: 80),
                                child: const Text('↑↑↑↑↑↑', style: TextStyle(color: Color(0XFF63D763))),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  const Text('搜索出来的视频 ', style: TextStyle(color: Color(0XFF63D763), fontSize: 18)),
                                  const Text('评论3个视频', style: TextStyle(color: Color(0XFFFF00FF), fontSize: 17, fontWeight: FontWeight.bold)),
                                ],
                              ),
                              const Text('快手评论完，记得去➡️抖音➡️哔哩哔哩➡️小红书评论一下哦', style: TextStyle(color: Color(0XFFFF0000), fontSize: 16, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 12),
                              const Text('不懂的看下图', style: TextStyle(color: Color(0XFFFF0000), fontSize: 16, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 8),
                              const Text('下方图片教程仅作为参考，具体评论上方的文字即可。', style: TextStyle(color: Color(0XFFFF0000), fontSize: 16, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 8),
                              const Text('1.搜索', style: TextStyle(color: Color(0XFF63D763), fontSize: 15)),
                              const SizedBox(height: 10),
                              Image.asset(
                                'images/image1.png',
                                width: 250,
                              ),
                              const Text('评论成功', style: TextStyle(color: Color(0XFF63D763), fontSize: 15)),
                              const SizedBox(height: 10),
                              Image.asset(
                                'images/image2.png',
                                width: 250,
                              ),
                              const SizedBox(height: 10),
                              const Text('↓↓↓点下面客服入口发3张评论截图领取↓↓↓', style: TextStyle(color: Color(0XFF63D763), fontSize: 15)),
                              const SizedBox(height: 13),
                              Padding(
                                padding: const EdgeInsets.only(left: 40),
                                child: GestureDetector(
                                  onTap:
                                  //     (){
                                  //   // Navigator.pushNamed(context, '/fore');
                                  //   Navigator.push(
                                  //     context,
                                  //     MaterialPageRoute(
                                  //       builder: (context) => WebSocketChatScreen(),
                                  //     ),
                                  //   );
                                  // },
                                      () async {
                                    try {
                                      final guestData = await _authService.guestLogin();
                                      if (!mounted) return; // চেক করুন যদি widget unmounted হয়ে যায়

                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => WebSocketChatScreen(
                                            guestId: guestData['guest_id']!,
                                            username: guestData['username']!,
                                          ),
                                        ),
                                      );
                                    } catch (e) {
                                      if (!mounted) return;
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text(e.toString())),
                                      );
                                    }
                                  },
                                  //     () async {
                                  //   try {
                                  //     final guestData = await _authService.guestLogin();
                                  //     Navigator.push(
                                  //       context,
                                  //       MaterialPageRoute(
                                  //         builder: (context) => WebSocketChatScreen(
                                  //           guestId: guestData['guest_id']!,
                                  //           username: guestData['username']!,
                                  //         ),
                                  //       ),
                                  //     );
                                  //   } catch (e) {
                                  //     ScaffoldMessenger.of(context).showSnackBar(
                                  //       SnackBar(content: Text(e.toString())),
                                  //     );
                                  //   }
                                  // },
                                  // onTap: _toggleChat,
                                  child: Image.asset(
                                    'images/button.png',
                                    width: 200,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              const Text('客服入口示图:', style: TextStyle(color: Color(0XFF63D763), fontSize: 15)),
                              const SizedBox(height: 10),
                              Image.asset(
                                'images/image3.png',
                                width: 250,
                              ),
                              const Text('↑↑↑评论完截图给客服领永久会员↑↑↑', style: TextStyle(color: Color(0XFF63D763), fontSize: 15)),
                              const SizedBox(height: 5),
                              const Text('（温馨提醒）领取完会员后请保管好会员账号密码。', style: TextStyle(color: Color(0XFF63D763), fontSize: 15)),
                              const SizedBox(height: 5),
                              const Text(' 注意:先评论再联系客服，删评论者，系统无法检测到，否则领取不到', style: TextStyle(color: Color(0XFFFF0000), fontSize: 15)),
                            ],
                          ),
                        ),
                      )
                    ],
                  ),
                ),
              ),
            ),

            // Chat overlay
          ],
        ),
      ),
    );
  }
}


class AuthService {
  final String _apiUrl = "http://192.168.0.202:5200/guest";
  bool _isLoggingIn = false; // লগিন প্রক্রিয়া চলছে কিনা তা ট্র্যাক করার জন্য

  Future<Map<String, String>> guestLogin() async {
    if (_isLoggingIn) {
      throw Exception('Login request already in progress');
    }

    _isLoggingIn = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedGuestId = prefs.getString('guest_id');
      final savedUsername = prefs.getString('username');

      // যদি আগে থেকে ডাটা থাকে তাহলে রিটার্ন করুন
      if (savedGuestId != null && savedUsername != null) {
        _isLoggingIn = false;
        return {
          'guest_id': savedGuestId,
          'username': savedUsername,
        };
      }

      // নতুন লগিন তৈরি করুন
      final response = await http.post(
        Uri.parse(_apiUrl),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final newGuestId = data['guest_id'];
        final newUsername = data['username'];

        // নতুন ডাটা সেভ করুন
        await prefs.setString('guest_id', newGuestId);
        await prefs.setString('username', newUsername);

        _isLoggingIn = false;
        return {
          'guest_id': newGuestId,
          'username': newUsername,
        };
      } else {
        _isLoggingIn = false;
        throw Exception('Failed to login as guest');
      }
    } catch (e) {
      _isLoggingIn = false;
      throw Exception('Error: $e');
    }
  }
}


// class AuthService {
//   final String _apiUrl = "http://192.168.0.202:5200/guest";
//
//   Future<Map<String, String>> guestLogin() async {
//     try {
//       final response = await http.post(
//         Uri.parse(_apiUrl),
//         headers: {'Content-Type': 'application/json'},
//       );
//
//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         return {
//           'guest_id': data['guest_id'],
//           'username': data['username'],
//         };
//       } else {
//         throw Exception('Failed to login as guest');
//       }
//     } catch (e) {
//       throw Exception('Error: $e');
//     }
//   }
// }