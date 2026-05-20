import 'package:jia/features/items/data/models/item.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// 数据库帮助类
class DatabaseHelper {
  DatabaseHelper._init();

  /// 单例实例
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  /// 获取数据库实例
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('my_belongings.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        category TEXT,
        quantity INTEGER DEFAULT 1,
        standard_quantity INTEGER DEFAULT 1,
        description TEXT,
        status TEXT DEFAULT '充足',
        location TEXT,
        acquired_date TEXT,
        price REAL,
        disposal_method TEXT,
        image_path TEXT,
        notes TEXT,
        created_at TEXT,
        updated_at TEXT
      )
    ''');
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE items ADD COLUMN standard_quantity INTEGER DEFAULT 1',
      );
    }
  }

  /// 插入物品
  Future<int> insertItem(Item item) async {
    final db = await database;
    return db.insert('items', item.toMap());
  }

  /// 获取所有物品
  Future<List<Item>> getAllItems() async {
    final db = await database;
    final result = await db.query('items', orderBy: 'created_at DESC');
    return result.map(Item.fromMap).toList();
  }

  /// 根据状态获取物品
  Future<List<Item>> getItemsByStatus(String status) async {
    final db = await database;
    final result = await db.query(
      'items',
      where: 'status = ?',
      whereArgs: [status],
      orderBy: 'created_at DESC',
    );
    return result.map(Item.fromMap).toList();
  }

  /// 根据分类获取物品
  Future<List<Item>> getItemsByCategory(String category) async {
    final db = await database;
    final result = await db.query(
      'items',
      where: 'category = ?',
      whereArgs: [category],
      orderBy: 'created_at DESC',
    );
    return result.map(Item.fromMap).toList();
  }

  /// 搜索物品
  Future<List<Item>> searchItems(String keyword) async {
    final db = await database;
    final result = await db.query(
      'items',
      where: 'name LIKE ? OR description LIKE ? OR category LIKE ?',
      whereArgs: ['%$keyword%', '%$keyword%', '%$keyword%'],
      orderBy: 'created_at DESC',
    );
    return result.map(Item.fromMap).toList();
  }

  /// 更新物品
  Future<int> updateItem(Item item) async {
    final db = await database;
    return db.update(
      'items',
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  /// 删除物品
  Future<int> deleteItem(int id) async {
    final db = await database;
    return db.delete(
      'items',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// 获取所有分类
  Future<List<String>> getAllCategories() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT DISTINCT category FROM items WHERE category IS NOT NULL',
    );
    return result.map((map) => map['category']! as String).toList();
  }

  /// 清空所有物品
  Future<int> clearAllItems() async {
    final db = await database;
    return db.delete('items');
  }
}
