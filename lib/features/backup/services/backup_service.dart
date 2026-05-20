import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:jia/core/database/database_helper.dart';
import 'package:jia/features/items/data/models/item.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// 备份服务
class BackupService {
  /// 导出数据
  Future<void> exportData() async {
    final items = await DatabaseHelper.instance.getAllItems();
    final appDir = await getApplicationDocumentsDirectory();

    final archive = Archive();

    final jsonData = jsonEncode(items.map((item) => item.toMap()).toList());
    archive.addFile(
      ArchiveFile('data.json', jsonData.length, utf8.encode(jsonData)),
    );

    for (final item in items) {
      if (item.imagePath != null) {
        final imageFile = File(item.imagePath!);
        if (imageFile.existsSync()) {
          final bytes = await imageFile.readAsBytes();
          final fileName = item.imagePath!.split('/').last;
          archive.addFile(ArchiveFile('images/$fileName', bytes.length, bytes));
        }
      }
    }

    final zipData = ZipEncoder().encode(archive);

    final timestamp = DateTime.now().toString().substring(0, 10);
    final exportPath = '${appDir.path}/jia_backup_$timestamp.zip';
    final exportFile = File(exportPath);
    await exportFile.writeAsBytes(zipData);

    await Share.shareXFiles(
      [XFile(exportPath)],
      subject: '家 - 数据备份',
    );
  }

  /// 导入数据，返回导入的物品数量
  Future<int?> importData() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['zip'],
    );

    if (result == null || result.files.isEmpty) return null;

    final filePath = result.files.first.path;
    if (filePath == null) return null;

    final zipFile = File(filePath);
    final bytes = await zipFile.readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes);

    final dataFile = archive.files.firstWhere(
      (f) => f.name == 'data.json',
      orElse: () => throw Exception('无效的备份文件：找不到 data.json'),
    );

    final jsonString = utf8.decode(dataFile.content as List<int>);
    final jsonList = jsonDecode(jsonString) as List<dynamic>;

    final appDir = await getApplicationDocumentsDirectory();
    final imagesDir = Directory('${appDir.path}/images');
    if (!imagesDir.existsSync()) {
      await imagesDir.create(recursive: true);
    }

    await DatabaseHelper.instance.clearAllItems();

    for (final json in jsonList) {
      final map = Map<String, dynamic>.from(json as Map);

      if (map['image_path'] != null) {
        final oldPath = map['image_path'] as String;
        final fileName = oldPath.split('/').last.split(r'\').last;

        final imageFile = archive.files.firstWhere(
          (f) => f.name.endsWith(fileName),
          orElse: () => ArchiveFile('', 0, []),
        );

        if (imageFile.size > 0) {
          final newPath = '${imagesDir.path}/$fileName';
          final file = File(newPath);
          await file.writeAsBytes(imageFile.content as List<int>);
          map['image_path'] = newPath;
        } else {
          map['image_path'] = null;
        }
      }

      map.remove('id');

      final item = Item.fromMap(map);
      await DatabaseHelper.instance.insertItem(item);
    }

    return jsonList.length;
  }
}
