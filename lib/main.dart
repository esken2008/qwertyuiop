import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:table_calendar/table_calendar.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Планировщик сотрудников',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: LoginPage(),
    );
  }
}

class User {
  int id;
  String username;
  String password;
  String fullName;
  bool isAdmin;
  
  User({
    required this.id,
    required this.username,
    required this.password,
    required this.fullName,
    this.isAdmin = false,
  });
  
  Map<String, dynamic> toJson() => {
    'id': id,
    'username': username,
    'password': password,
    'fullName': fullName,
    'isAdmin': isAdmin,
  };
  
  factory User.fromJson(Map<String, dynamic> json) => User(
    id: json['id'],
    username: json['username'],
    password: json['password'],
    fullName: json['fullName'],
    isAdmin: json['isAdmin'],
  );
}

class Record {
  int id;
  int userId;
  DateTime date;
  String activity;
  String status;
  
  Record({
    required this.id,
    required this.userId,
    required this.date,
    required this.activity,
    required this.status,
  });
  
  Map<String, dynamic> toJson() => {
    'id': id,
    'userId': userId,
    'date': date.toIso8601String(),
    'activity': activity,
    'status': status,
  };
  
  factory Record.fromJson(Map<String, dynamic> json) => Record(
    id: json['id'],
    userId: json['userId'],
    date: DateTime.parse(json['date']),
    activity: json['activity'],
    status: json['status'],
  );
  
  Color getColor() {
    switch(status) {
      case 'work':
        return Colors.green[100]!;
      case 'vacation':
        return Colors.blue[100]!;
      case 'sick':
        return Colors.red[100]!;
      case 'business_trip':
        return Colors.orange[100]!;
      default:
        return Colors.grey[100]!;
    }
  }
  
  String getStatusText() {
    switch(status) {
      case 'work':
        return 'Работа';
      case 'vacation':
        return 'Отпуск';
      case 'sick':
        return 'Больничный';
      case 'business_trip':
        return 'Командировка';
      default:
        return status;
    }
  }
}

class DataService {
  static const String _usersKey = 'users';
  static const String _recordsKey = 'records';
  static const String _currentUserIdKey = 'current_user_id';
  
  SharedPreferences? _prefs;
  
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    await _initSampleData();
  }
  
  Future<void> _initSampleData() async {
    if (_prefs!.getString(_usersKey) == null) {
      List<User> sampleUsers = [
        User(id: 1, username: 'admin', password: 'admin123', fullName: 'Администратор', isAdmin: true),
        User(id: 2, username: 'ivanov', password: '123', fullName: 'Иванов Иван'),
        User(id: 3, username: 'petrov', password: '123', fullName: 'Петров Петр'),
        User(id: 4, username: 'sidorov', password: '123', fullName: 'Сидоров Сидор'),
        User(id: 5, username: 'smirnova', password: '123', fullName: 'Смирнова Анна'),
      ];
      
      List<Record> sampleRecords = [
        Record(id: 1, userId: 2, date: DateTime.now(), activity: 'Разработка проекта', status: 'work'),
        Record(id: 2, userId: 2, date: DateTime.now().add(Duration(days: 1)), activity: 'Встреча с клиентом', status: 'work'),
        Record(id: 3, userId: 3, date: DateTime.now(), activity: 'Отдых в Сочи', status: 'vacation'),
        Record(id: 4, userId: 4, date: DateTime.now(), activity: 'Грипп', status: 'sick'),
        Record(id: 5, userId: 5, date: DateTime.now().add(Duration(days: 1)), activity: 'Командировка в Москву', status: 'business_trip'),
      ];
      
      await saveUsers(sampleUsers);
      await saveRecords(sampleRecords);
    }
  }
  
  Future<void> saveUsers(List<User> users) async {
    String jsonString = jsonEncode(users.map((u) => u.toJson()).toList());
    await _prefs!.setString(_usersKey, jsonString);
  }
  
  List<User> getUsers() {
    String? jsonString = _prefs!.getString(_usersKey);
    if (jsonString == null) return [];
    List<dynamic> jsonList = jsonDecode(jsonString);
    return jsonList.map((j) => User.fromJson(j)).toList();
  }
  
  Future<void> saveRecords(List<Record> records) async {
    String jsonString = jsonEncode(records.map((r) => r.toJson()).toList());
    await _prefs!.setString(_recordsKey, jsonString);
  }
  
  List<Record> getRecords() {
    String? jsonString = _prefs!.getString(_recordsKey);
    if (jsonString == null) return [];
    List<dynamic> jsonList = jsonDecode(jsonString);
    return jsonList.map((j) => Record.fromJson(j)).toList();
  }
  
  User? login(String username, String password) {
    List<User> users = getUsers();
    try {
      return users.firstWhere((u) => u.username == username && u.password == password);
    } catch (e) {
      return null;
    }
  }
  
  Future<void> setCurrentUser(int userId) async {
    await _prefs!.setInt(_currentUserIdKey, userId);
  }
  
  int? getCurrentUserId() {
    return _prefs!.getInt(_currentUserIdKey);
  }
  
  Future<void> logout() async {
    await _prefs!.remove(_currentUserIdKey);
  }
  
  User? getCurrentUser() {
    int? userId = getCurrentUserId();
    if (userId == null) return null;
    List<User> users = getUsers();
    try {
      return users.firstWhere((u) => u.id == userId);
    } catch (e) {
      return null;
    }
  }
  
  int getNextUserId() {
    List<User> users = getUsers();
    if (users.isEmpty) return 1;
    return users.map((u) => u.id).reduce((a, b) => a > b ? a : b) + 1;
  }
  
  int getNextRecordId() {
    List<Record> records = getRecords();
    if (records.isEmpty) return 1;
    return records.map((r) => r.id).reduce((a, b) => a > b ? a : b) + 1;
  }
  
  Future<void> addUser(User user) async {
    List<User> users = getUsers();
    users.add(user);
    await saveUsers(users);
  }
  
  Future<void> deleteUser(int userId) async {
    List<User> users = getUsers();
    users.removeWhere((u) => u.id == userId);
    await saveUsers(users);
    
    List<Record> records = getRecords();
    records.removeWhere((r) => r.userId == userId);
    await saveRecords(records);
  }
  
  Future<void> addRecord(Record record) async {
    List<Record> records = getRecords();
    records.add(record);
    await saveRecords(records);
  }
  
  Future<void> updateRecord(Record updatedRecord) async {
    List<Record> records = getRecords();
    int index = records.indexWhere((r) => r.id == updatedRecord.id);
    if (index != -1) {
      records[index] = updatedRecord;
      await saveRecords(records);
    }
  }
  
  Future<void> deleteRecord(int recordId) async {
    List<Record> records = getRecords();
    records.removeWhere((r) => r.id == recordId);
    await saveRecords(records);
  }
  
  List<Record> getRecordsForUser(int userId) {
    List<Record> records = getRecords();
    return records.where((r) => r.userId == userId).toList();
  }
  
  List<Record> getRecordsForDate(DateTime date) {
    List<Record> records = getRecords();
    return records.where((r) => 
      r.date.year == date.year && 
      r.date.month == date.month && 
      r.date.day == date.day
    ).toList();
  }
}

final DataService dataService = DataService();

class LoginPage extends StatefulWidget {
  @override
  _LoginPageState createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = true;
  
  @override
  void initState() {
    super.initState();
    _initData();
  }
  
  Future<void> _initData() async {
    await dataService.init();
    setState(() {
      _isLoading = false;
    });
    
    User? currentUser = dataService.getCurrentUser();
    if (currentUser != null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => MainPage(user: currentUser)),
      );
    }
  }
  
  void _login() async {
    String username = _usernameController.text.trim();
    String password = _passwordController.text.trim();
    
    if (username.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Введите логин и пароль')),
      );
      return;
    }
    
    User? user = dataService.login(username, password);
    
    if (user != null) {
      await dataService.setCurrentUser(user.id);
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => MainPage(user: user)),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Неверный логин или пароль')),
      );
    }
  }
  
  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.blue[800]!, Colors.blue[400]!],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.all(24.0),
              child: Card(
                elevation: 8,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.people_alt,
                        size: 64,
                        color: Colors.blue[800],
                      ),
                      SizedBox(height: 16),
                      Text(
                        'Планировщик сотрудников',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue[800],
                        ),
                      ),
                      SizedBox(height: 32),
                      TextField(
                        controller: _usernameController,
                        decoration: InputDecoration(
                          labelText: 'Логин',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          prefixIcon: Icon(Icons.person),
                        ),
                      ),
                      SizedBox(height: 16),
                      TextField(
                        controller: _passwordController,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: 'Пароль',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          prefixIcon: Icon(Icons.lock),
                        ),
                      ),
                      SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _login,
                          style: ElevatedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            'Войти',
                            style: TextStyle(fontSize: 18),
                          ),
                        ),
                      ),
                      SizedBox(height: 16),
                      Text(
                        'Тестовые учетные записи:\nadmin / admin123\nivanov / 123',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MainPage extends StatefulWidget {
  final User user;
  
  MainPage({required this.user});
  
  @override
  _MainPageState createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int _selectedIndex = 0;
  
  late List<Widget> _pages;
  
  @override
  void initState() {
    super.initState();
    _pages = [
      DashboardPage(user: widget.user),
      CalendarPage(user: widget.user),
      widget.user.isAdmin ? AdminPanelPage(user: widget.user) : ProfilePage(user: widget.user),
    ];
  }
  
  void _logout() async {
    await dataService.logout();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => LoginPage()),
    );
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Планировщик сотрудников'),
        actions: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              child: Text(
                '${widget.user.fullName} ${widget.user.isAdmin ? '(Админ)' : ''}',
                style: TextStyle(fontSize: 16),
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.exit_to_app),
            onPressed: _logout,
          ),
        ],
      ),
      body: _pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        items: [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Главная',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today),
            label: 'Календарь',
          ),
          BottomNavigationBarItem(
            icon: Icon(widget.user.isAdmin ? Icons.admin_panel_settings : Icons.person),
            label: widget.user.isAdmin ? 'Админ' : 'Профиль',
          ),
        ],
      ),
    );
  }
}

class DashboardPage extends StatefulWidget {
  final User user;
  
  DashboardPage({required this.user});
  
  @override
  _DashboardPageState createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  List<User> _users = [];
  User? _selectedUser;
  DateTime _today = DateTime.now();
  DateTime _tomorrow = DateTime.now().add(Duration(days: 1));
  
  @override
  void initState() {
    super.initState();
    _loadData();
  }
  
  void _loadData() {
    setState(() {
      _users = dataService.getUsers();
      _users.sort((a, b) => a.fullName.compareTo(b.fullName));
    });
  }
  
  Record? _getRecordForUserAndDate(int userId, DateTime date) {
    List<Record> records = dataService.getRecords();
    try {
      return records.firstWhere((r) => 
        r.userId == userId && 
        r.date.year == date.year && 
        r.date.month == date.month && 
        r.date.day == date.day
      );
    } catch (e) {
      return null;
    }
  }
  
  String _getStatusText(Record? record) {
    if (record == null) return 'Нет данных';
    return record.getStatusText();
  }
  
  @override
  Widget build(BuildContext context) {
    List<User> displayUsers = _selectedUser == null 
        ? _users 
        : _users.where((u) => u.id == _selectedUser!.id).toList();
    
    return Padding(
      padding: EdgeInsets.all(16.0),
      child: Column(
        children: [
          Card(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Icon(Icons.filter_list),
                  SizedBox(width: 16),
                  Expanded(
                    child: DropdownButtonFormField<User?>(
                      value: _selectedUser,
                      hint: Text('Все сотрудники'),
                      items: [
                        DropdownMenuItem<User?>(
                          value: null,
                          child: Text('Все сотрудники'),
                        ),
                        ..._users.map((user) {
                          return DropdownMenuItem<User?>(
                            value: user,
                            child: Text(user.fullName),
                          );
                        }),
                      ],
                      onChanged: (user) {
                        setState(() {
                          _selectedUser = user;
                        });
                      },
                      decoration: InputDecoration(
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          SizedBox(height: 16),
          
          Expanded(
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Занятость сотрудников',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 16),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SingleChildScrollView(
                          child: DataTable(
                            columns: [
                              DataColumn(label: Text('Сотрудник')),
                              DataColumn(label: Text('Сегодня')),
                              DataColumn(label: Text('Завтра')),
                              DataColumn(label: Text('Статус')),
                            ],
                            rows: displayUsers.map((user) {
                              Record? todayRecord = _getRecordForUserAndDate(user.id, _today);
                              Record? tomorrowRecord = _getRecordForUserAndDate(user.id, _tomorrow);
                              
                              return DataRow(
                                cells: [
                                  DataCell(Text(user.fullName)),
                                  DataCell(
                                    Container(
                                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: todayRecord?.getColor() ?? Colors.grey[100],
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(todayRecord?.activity ?? '—'),
                                    ),
                                  ),
                                  DataCell(
                                    Container(
                                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: tomorrowRecord?.getColor() ?? Colors.grey[100],
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(tomorrowRecord?.activity ?? '—'),
                                    ),
                                  ),
                                  DataCell(
                                    Container(
                                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: todayRecord?.getColor() ?? Colors.grey[100],
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(color: Colors.grey[300]!),
                                      ),
                                      child: Text(_getStatusText(todayRecord)),
                                    ),
                                  ),
                                ],
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CalendarPage extends StatefulWidget {
  final User user;
  
  CalendarPage({required this.user});
  
  @override
  _CalendarPageState createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  Map<DateTime, List<Record>> _recordsByDay = {};
  List<User> _users = [];
  User? _selectedUser;
  
  @override
  void initState() {
    super.initState();
    _loadData();
    _selectedDay = _focusedDay;
  }
  
  void _loadData() {
    setState(() {
      _users = dataService.getUsers();
      _users.sort((a, b) => a.fullName.compareTo(b.fullName));
      _groupRecordsByDay();
    });
  }
  
  void _groupRecordsByDay() {
    _recordsByDay = {};
    List<Record> allRecords = dataService.getRecords();
    
    if (_selectedUser != null) {
      allRecords = allRecords.where((r) => r.userId == _selectedUser!.id).toList();
    }
    
    for (var record in allRecords) {
      DateTime day = DateTime(record.date.year, record.date.month, record.date.day);
      if (_recordsByDay[day] == null) {
        _recordsByDay[day] = [];
      }
      _recordsByDay[day]!.add(record);
    }
  }
  
  List<Record> _getRecordsForDay(DateTime day) {
    return _recordsByDay[DateTime(day.year, day.month, day.day)] ?? [];
  }
  
  void _showAddEditDialog({Record? recordToEdit}) {
    final isEditing = recordToEdit != null;
    final _activityController = TextEditingController(text: recordToEdit?.activity ?? '');
    String _selectedStatus = recordToEdit?.status ?? 'work';
    DateTime _selectedDate = recordToEdit?.date ?? _selectedDay ?? DateTime.now();
    User? _selectedUserForRecord;
    
    if (!widget.user.isAdmin) {
      _selectedUserForRecord = widget.user;
    }
    
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text(isEditing ? 'Редактировать запись' : 'Добавить запись'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.user.isAdmin)
                      DropdownButtonFormField<User>(
                        value: _selectedUserForRecord,
                        hint: Text('Выберите сотрудника'),
                        items: _users.map((user) {
                          return DropdownMenuItem<User>(
                            value: user,
                            child: Text(user.fullName),
                          );
                        }).toList(),
                        onChanged: (user) {
                          setState(() {
                            _selectedUserForRecord = user;
                          });
                        },
                        decoration: InputDecoration(
                          labelText: 'Сотрудник',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    SizedBox(height: 16),
                    ListTile(
                      title: Text('Дата: ${DateFormat('dd.MM.yyyy').format(_selectedDate)}'),
                      trailing: Icon(Icons.calendar_today),
                      onTap: () async {
                        DateTime? picked = await showDatePicker(
                          context: context,
                          initialDate: _selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) {
                          setState(() {
                            _selectedDate = picked;
                          });
                        }
                      },
                    ),
                    SizedBox(height: 16),
                    TextField(
                      controller: _activityController,
                      decoration: InputDecoration(
                        labelText: 'Чем занят',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 3,
                    ),
                    SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: _selectedStatus,
                      items: [
                        DropdownMenuItem(value: 'work', child: Text('Работа')),
                        DropdownMenuItem(value: 'vacation', child: Text('Отпуск')),
                        DropdownMenuItem(value: 'sick', child: Text('Больничный')),
                        DropdownMenuItem(value: 'business_trip', child: Text('Командировка')),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _selectedStatus = value!;
                        });
                      },
                      decoration: InputDecoration(
                        labelText: 'Статус',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('Отмена'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (_activityController.text.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Введите описание')),
                      );
                      return;
                    }
                    
                    if (widget.user.isAdmin && _selectedUserForRecord == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Выберите сотрудника')),
                      );
                      return;
                    }
                    
                    int userId = widget.user.isAdmin 
                        ? _selectedUserForRecord!.id 
                        : widget.user.id;
                    
                    if (isEditing) {
                      Record updated = Record(
                        id: recordToEdit!.id,
                        userId: userId,
                        date: _selectedDate,
                        activity: _activityController.text,
                        status: _selectedStatus,
                      );
                      await dataService.updateRecord(updated);
                    } else {
                      Record newRecord = Record(
                        id: dataService.getNextRecordId(),
                        userId: userId,
                        date: _selectedDate,
                        activity: _activityController.text,
                        status: _selectedStatus,
                      );
                      await dataService.addRecord(newRecord);
                    }
                    
                    Navigator.pop(context);
                    _loadData();
                  },
                  child: Text(isEditing ? 'Сохранить' : 'Добавить'),
                ),
              ],
            );
          },
        );
      },
    );
  }
  
  void _showDeleteDialog(Record record) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Удаление записи'),
          content: Text('Вы уверены, что хотите удалить эту запись?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Отмена'),
            ),
            ElevatedButton(
              onPressed: () async {
                await dataService.deleteRecord(record.id);
                Navigator.pop(context);
                _loadData();
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: Text('Удалить'),
            ),
          ],
        );
      },
    );
  }
  
  bool _canEditRecord(Record record) {
    return widget.user.isAdmin || record.userId == widget.user.id;
  }
  
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(8.0),
      child: Column(
        children: [
          if (widget.user.isAdmin)
            Card(
              child: Padding(
                padding: EdgeInsets.all(8.0),
                child: Row(
                  children: [
                    Icon(Icons.filter_list),
                    SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<User?>(
                        value: _selectedUser,
                        hint: Text('Все сотрудники'),
                        items: [
                          DropdownMenuItem<User?>(
                            value: null,
                            child: Text('Все сотрудники'),
                          ),
                          ..._users.map((user) {
                            return DropdownMenuItem<User?>(
                              value: user,
                              child: Text(user.fullName),
                            );
                          }),
                        ],
                        onChanged: (user) {
                          setState(() {
                            _selectedUser = user;
                            _groupRecordsByDay();
                          });
                        },
                        decoration: InputDecoration(
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          
          Card(
            child: TableCalendar(
              firstDay: DateTime.utc(2020, 1, 1),
              lastDay: DateTime.utc(2030, 12, 31),
              focusedDay: _focusedDay,
              calendarFormat: _calendarFormat,
              selectedDayPredicate: (day) {
                return isSameDay(_selectedDay, day);
              },
              onDaySelected: (selectedDay, focusedDay) {
                setState(() {
                  _selectedDay = selectedDay;
                  _focusedDay = focusedDay;
                });
              },
              onFormatChanged: (format) {
                setState(() {
                  _calendarFormat = format;
                });
              },
              onPageChanged: (focusedDay) {
                _focusedDay = focusedDay;
              },
              eventLoader: _getRecordsForDay,
              calendarBuilders: CalendarBuilders(
                markerBuilder: (context, day, events) {
                  if (events.isNotEmpty) {
                    return Positioned(
                      bottom: 1,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.blue,
                        ),
                      ),
                    );
                  }
                  return null;
                },
              ),
            ),
          ),
          
          SizedBox(height: 8),
          
          if (!widget.user.isAdmin || widget.user.isAdmin)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: ElevatedButton.icon(
                onPressed: () => _showAddEditDialog(),
                icon: Icon(Icons.add),
                label: Text('Добавить запись'),
                style: ElevatedButton.styleFrom(
                  minimumSize: Size(double.infinity, 45),
                ),
              ),
            ),
          
          SizedBox(height: 8),
          
          Expanded(
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Записи на ${DateFormat('dd.MM.yyyy').format(_selectedDay ?? _focusedDay)}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Expanded(
                      child: _getRecordsForDay(_selectedDay ?? _focusedDay).isEmpty
                          ? Center(
                              child: Text('Нет записей на этот день'),
                            )
                          : ListView.builder(
                              itemCount: _getRecordsForDay(_selectedDay ?? _focusedDay).length,
                              itemBuilder: (context, index) {
                                Record record = _getRecordsForDay(_selectedDay ?? _focusedDay)[index];
                                User? user = _users.firstWhere((u) => u.id == record.userId);
                                
                                return Card(
                                  margin: EdgeInsets.symmetric(vertical: 4),
                                  color: record.getColor(),
                                  child: ListTile(
                                    title: Text(user.fullName),
                                    subtitle: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(record.activity),
                                        Text(
                                          'Статус: ${record.getStatusText()}',
                                          style: TextStyle(fontWeight: FontWeight.bold),
                                        ),
                                      ],
                                    ),
                                    trailing: _canEditRecord(record)
                                        ? Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              IconButton(
                                                icon: Icon(Icons.edit, color: Colors.blue),
                                                onPressed: () => _showAddEditDialog(recordToEdit: record),
                                              ),
                                              IconButton(
                                                icon: Icon(Icons.delete, color: Colors.red),
                                                onPressed: () => _showDeleteDialog(record),
                                              ),
                                            ],
                                          )
                                        : null,
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ProfilePage extends StatefulWidget {
  final User user;
  
  ProfilePage({required this.user});
  
  @override
  _ProfilePageState createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  List<Record> _myRecords = [];
  
  @override
  void initState() {
    super.initState();
    _loadRecords();
  }
  
  void _loadRecords() {
    setState(() {
      _myRecords = dataService.getRecordsForUser(widget.user.id);
      _myRecords.sort((a, b) => b.date.compareTo(a.date));
    });
  }
  
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: Colors.blue[100],
                    child: Icon(
                      Icons.person,
                      size: 50,
                      color: Colors.blue[800],
                    ),
                  ),
                  SizedBox(height: 16),
                  Text(
                    widget.user.fullName,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Логин: ${widget.user.username}',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          SizedBox(height: 16),
          
          Text(
            'Мои записи',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          
          SizedBox(height: 8),
          
          Expanded(
            child: ListView.builder(
              itemCount: _myRecords.length,
              itemBuilder: (context, index) {
                Record record = _myRecords[index];
                return Card(
                  margin: EdgeInsets.symmetric(vertical: 4),
                  color: record.getColor(),
                  child: ListTile(
                    title: Text(DateFormat('dd.MM.yyyy').format(record.date)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(record.activity),
                        Text(
                          'Статус: ${record.getStatusText()}',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class AdminPanelPage extends StatefulWidget {
  final User user;
  
  AdminPanelPage({required this.user});
  
  @override
  _AdminPanelPageState createState() => _AdminPanelPageState();
}

class _AdminPanelPageState extends State<AdminPanelPage> {
  List<User> _users = [];
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _fullNameController = TextEditingController();
  
  @override
  void initState() {
    super.initState();
    _loadUsers();
  }
  
  void _loadUsers() {
    setState(() {
      _users = dataService.getUsers();
      _users.removeWhere((u) => u.isAdmin);
      _users.sort((a, b) => a.fullName.compareTo(b.fullName));
    });
  }
  
  void _addUser() {
    String username = _usernameController.text.trim();
    String password = _passwordController.text.trim();
    String fullName = _fullNameController.text.trim();
    
    if (username.isEmpty || password.isEmpty || fullName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Заполните все поля')),
      );
      return;
    }
    
    List<User> existingUsers = dataService.getUsers();
    if (existingUsers.any((u) => u.username == username)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Пользователь с таким логином уже существует')),
      );
      return;
    }
    
    User newUser = User(
      id: dataService.getNextUserId(),
      username: username,
      password: password,
      fullName: fullName,
      isAdmin: false,
    );
    
    dataService.addUser(newUser);
    
    _usernameController.clear();
    _passwordController.clear();
    _fullNameController.clear();
    
    _loadUsers();
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Сотрудник добавлен')),
    );
  }
  
  void _deleteUser(int userId) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Удаление сотрудника'),
          content: Text('Вы уверены, что хотите удалить этого сотрудника?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Отмена'),
            ),
            ElevatedButton(
              onPressed: () async {
                await dataService.deleteUser(userId);
                Navigator.pop(context);
                _loadUsers();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Сотрудник удален')),
                );
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: Text('Удалить'),
            ),
          ],
        );
      },
    );
  }
  
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Добавить нового сотрудника',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 16),
                  TextField(
                    controller: _usernameController,
                    decoration: InputDecoration(
                      labelText: 'Логин',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  SizedBox(height: 8),
                  TextField(
                    controller: _passwordController,
                    decoration: InputDecoration(
                      labelText: 'Пароль',
                      border: OutlineInputBorder(),
                    ),
                    obscureText: true,
                  ),
                  SizedBox(height: 8),
                  TextField(
                    controller: _fullNameController,
                    decoration: InputDecoration(
                      labelText: 'ФИО',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _addUser,
                      child: Text('Добавить сотрудника'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          SizedBox(height: 16),
          
          Text(
            'Список сотрудников',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          
          SizedBox(height: 8),
          
          Expanded(
            child: ListView.builder(
              itemCount: _users.length,
              itemBuilder: (context, index) {
                User user = _users[index];
                return Card(
                  margin: EdgeInsets.symmetric(vertical: 4),
                  child: ListTile(
                    title: Text(user.fullName),
                    subtitle: Text('Логин: ${user.username}'),
                    trailing: IconButton(
                      icon: Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _deleteUser(user.id),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}