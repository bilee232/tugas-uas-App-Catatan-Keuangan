import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DBHelper {
  static Database? _database;

  Future<Database> get db async {
    if (_database != null) return _database!;
    _database = await initDb();
    return _database!;
  }

  initDb() async {
    String sql =
        'CREATE TABLE user(id INTEGER PRIMARY KEY AUTOINCREMENT, username TEXT, password TEXT)';
    String path = join(await getDatabasesPath(), 'user_data.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute(sql);
      },
    );
  }

  // fungsi untuk menambahkan data user ke database
  Future<int> register(String username, String password) async {
    var dbClient = await db;
    return await dbClient.insert('user', {
      'username': username,
      'password': password,
    });
  }

  // fungsi untuk membaca data user dari database
  Future<bool> checkLogin(String username, String password) async {
    var dbClient = await db;

    // Perbaikan 1: Mengubah 'users' menjadi 'user' sesuai nama tabel saat initDb
    // Perbaikan 2: Menggunakan '?' untuk parameterizer query agar aman dari SQL Injection
    var result = await dbClient.rawQuery(
      "SELECT * FROM user WHERE username = ? AND password = ?",
      [username, password],
    );

    return result.isNotEmpty;
  }
}
