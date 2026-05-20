import 'dart:async';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:jia/core/api/api_client.dart';
import 'package:jia/core/api/api_endpoints.dart';
import 'package:jia/features/food/data/models/food.dart';
import 'package:jia/features/food/data/repositories/food_repository.dart';

class FoodFormPage extends StatefulWidget {
  const FoodFormPage({super.key, this.food});
  final Food? food;

  @override
  State<FoodFormPage> createState() => _FoodFormPageState();
}

class _FoodFormPageState extends State<FoodFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _repository = FoodRepository();
  bool _isLoading = false;
  bool _isAnalyzing = false;
  String? _imagePath;
  final ImagePicker _picker = ImagePicker();

  // === 控制器映射 ===
  late final Map<String, TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    _imagePath = widget.food?.imagePath;
    _initControllers();
  }

  Future<void> _pickImage(ImageSource source) async {
    final pickedFile = await _picker.pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );

    if (pickedFile != null) {
      final croppedFile = await ImageCropper().cropImage(
        sourcePath: pickedFile.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        compressQuality: 85,
        maxWidth: 1024,
        maxHeight: 1024,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: '裁剪图片',
            toolbarColor: Colors.teal,
            toolbarWidgetColor: Colors.white,
            // statusBarColor: Colors.teal, // Deprecated and removed
            initAspectRatio: CropAspectRatioPreset.square,
            lockAspectRatio: true,
          ),
          IOSUiSettings(
            title: '裁剪图片',
            doneButtonTitle: '完成',
            cancelButtonTitle: '取消',
          ),
        ],
      );

      if (croppedFile != null) {
        setState(() => _isLoading = true);
        try {
          final url = await _uploadImage(File(croppedFile.path));
          if (url != null) {
            setState(() {
              _imagePath = url;
            });
          }
        } on Exception catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('图片上传失败: $e')),
            );
          }
        } finally {
          if (mounted) {
            setState(() => _isLoading = false);
          }
        }
      }
    }
  }

  Future<String?> _uploadImage(File file) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        file.path,
        filename: file.path.split('/').last,
      ),
    });

    final response = await ApiClient().post<Map<String, dynamic>>(
      '${ApiEndpoints.fileUpload}?folder=jia/food',
      data: formData,
    );

    final data = response.data!;
    if (data['code'] == 200 && data['data'] != null) {
      final fullUrl = (data['data'] as Map<String, dynamic>)['url'] as String;
      final match = RegExp(r'/static/upload/(.+)$').firstMatch(fullUrl);
      if (match != null) {
        return match.group(1);
      }
      return fullUrl;
    }
    throw Exception(data['msg'] ?? '上传失败');
  }

  String _getImageUrl(String path) {
    if (path.startsWith('http')) return path;
    return '${ApiEndpoints.baseUrl}/static/upload/$path';
  }

  void _showImagePicker() {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        builder: (context) => SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.photo_camera),
                title: const Text('拍照'),
                onTap: () {
                  Navigator.pop(context);
                  unawaited(_pickImage(ImageSource.camera));
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('从相册选择'),
                onTap: () {
                  Navigator.pop(context);
                  unawaited(_pickImage(ImageSource.gallery));
                },
              ),
              if (_imagePath != null)
                ListTile(
                  leading: const Icon(Icons.delete, color: Colors.red),
                  title: const Text(
                    '删除图片',
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() => _imagePath = null);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// 智能添加入口弹窗
  void _showSmartPicker() {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        builder: (context) => SafeArea(
          child: Wrap(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ).add(const EdgeInsets.only(top: 8)),
                child: Row(
                  children: [
                    Icon(
                      Icons.auto_awesome,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '智能添加 - AI 自动识别食物',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.photo_camera),
                title: const Text('拍照识别'),
                subtitle: const Text('拍摄食物包装或食物，AI 自动填写营养信息'),
                onTap: () {
                  Navigator.pop(context);
                  unawaited(_pickImageSmart(ImageSource.camera));
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('相册识别'),
                subtitle: const Text('选择食物图片，AI 自动填写营养信息'),
                onTap: () {
                  Navigator.pop(context);
                  unawaited(_pickImageSmart(ImageSource.gallery));
                },
              ),
              ListTile(
                leading: const Icon(Icons.edit_note),
                title: const Text('文字描述'),
                subtitle: const Text('输入食物名称，AI 自动查询营养数据'),
                onTap: () {
                  Navigator.pop(context);
                  _showTextInputDialog();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 拍照/选图 + AI 识别
  Future<void> _pickImageSmart(ImageSource source) async {
    final pickedFile = await _picker.pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    if (pickedFile == null) return;

    setState(() {
      _isLoading = true;
      _isAnalyzing = true;
    });

    try {
      // 先上传图片
      final imagePath = await _uploadImage(File(pickedFile.path));
      if (imagePath == null) throw Exception('图片上传失败');
      setState(() => _imagePath = imagePath);

      // 调 AI 识别
      final imageUrl = _getImageUrl(imagePath);
      await _analyzeFood(imageUrl: imageUrl);
    } on Exception catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('智能识别失败: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isAnalyzing = false;
        });
      }
    }
  }

  /// 文字输入对话框
  void _showTextInputDialog() {
    final textCtrl = TextEditingController();
    unawaited(
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('描述食物'),
          content: TextField(
            controller: textCtrl,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: '如：鸡胸肉、全麦面包、花生酱...',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () {
                final text = textCtrl.text.trim();
                Navigator.pop(ctx);
                if (text.isNotEmpty) {
                  unawaited(_analyzeFood(text: text));
                }
              },
              child: const Text('识别'),
            ),
          ],
        ),
      ).then((_) => textCtrl.dispose()),
    );
  }

  /// 调用后端 AI 分析食物并填充表单
  Future<void> _analyzeFood({String? imageUrl, String? text}) async {
    setState(() => _isAnalyzing = true);

    try {
      final response = await ApiClient().post<Map<String, dynamic>>(
        '${ApiEndpoints.copilotBase}/analyze-food',
        data: {
          if (imageUrl != null) 'image_url': imageUrl,
          if (text != null) 'text': text,
        },
      );

      if (!mounted) return;

      final data = response.data!;
      if (data['code'] == 200 && data['data'] != null) {
        final r = data['data'] as Map<String, dynamic>;
        setState(() {
          _fillField('name', r['name']);
          _fillField('alias', r['alias']);
          _fillField('description', r['description']);
          _fillField('serving_size', r['serving_size']);
          _fillField('serving_unit', r['serving_unit']);
          _fillField('energy', r['energy']);
          _fillField('protein', r['protein']);
          _fillField('carbohydrate', r['carbohydrate']);
          _fillField('fat', r['fat']);
          _fillField('water', r['water']);
          _fillField('fiber', r['fiber']);
          _fillField('sodium', r['sodium']);
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('智能识别完成，请检查并补充信息'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        throw Exception(data['msg'] ?? '识别失败');
      }
    } on Exception catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('识别失败: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isAnalyzing = false);
    }
  }

  /// 安全填充字段
  void _fillField(String key, dynamic value) {
    if (value == null || _controllers[key] == null) return;
    _controllers[key]!.text = value.toString();
  }

  void _initControllers() {
    final f = widget.food;
    _controllers = {
      'name': TextEditingController(text: f?.name),
      'alias': TextEditingController(text: f?.alias),
      'description': TextEditingController(text: f?.description),
      'barcode': TextEditingController(text: f?.barcode),
      'serving_size': TextEditingController(
        text: (f?.servingSize ?? 100.0).toString(),
      ),
      'serving_unit': TextEditingController(text: f?.servingUnit ?? 'g'),
      'energy': TextEditingController(text: f?.energy?.toString()),
      'protein': TextEditingController(text: f?.protein?.toString()),
      'carbohydrate': TextEditingController(text: f?.carbohydrate?.toString()),
      'fat': TextEditingController(text: f?.fat?.toString()),
      'water': TextEditingController(text: f?.water?.toString()),
      'fiber': TextEditingController(text: f?.fiber?.toString()),
      'ash': TextEditingController(text: f?.ash?.toString()),
      // 维生素
      'vitamin_a': TextEditingController(text: f?.vitaminA?.toString()),
      'carotene': TextEditingController(text: f?.carotene?.toString()),
      'retinol_eq': TextEditingController(text: f?.retinolEq?.toString()),
      'vitamin_b1': TextEditingController(text: f?.vitaminB1?.toString()),
      'vitamin_b2': TextEditingController(text: f?.vitaminB2?.toString()),
      'niacin': TextEditingController(text: f?.niacin?.toString()),
      'vitamin_c': TextEditingController(text: f?.vitaminC?.toString()),
      'vitamin_e': TextEditingController(text: f?.vitaminE?.toString()),
      // 矿物质
      'potassium': TextEditingController(text: f?.potassium?.toString()),
      'sodium': TextEditingController(text: f?.sodium?.toString()),
      'calcium': TextEditingController(text: f?.calcium?.toString()),
      'magnesium': TextEditingController(text: f?.magnesium?.toString()),
      'iron': TextEditingController(text: f?.iron?.toString()),
      'manganese': TextEditingController(text: f?.manganese?.toString()),
      'zinc': TextEditingController(text: f?.zinc?.toString()),
      'copper': TextEditingController(text: f?.copper?.toString()),
      'phosphorus': TextEditingController(text: f?.phosphorus?.toString()),
      'selenium': TextEditingController(text: f?.selenium?.toString()),
    };
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final data = <String, dynamic>{};
    _controllers.forEach((key, controller) {
      final value = controller.text.trim();
      if (value.isEmpty) {
        data[key] = null;
      } else if ([
        'name',
        'alias',
        'description',
        'barcode',
        'serving_unit',
      ].contains(key)) {
        data[key] = value;
      } else {
        data[key] = double.tryParse(value);
      }
    });

    data['image_path'] = _imagePath;

    try {
      if (widget.food == null) {
        await _repository.createFood(data);
      } else {
        await _repository.updateFood(widget.food!.id, data);
      }
      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(widget.food == null ? '创建成功' : '编辑成功')),
        );
      }
    } on Exception catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('保存失败: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(
          widget.food == null ? '新增食物' : '编辑食物',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        actions: [
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
            TextButton(
              onPressed: _save,
              child: const Text(
                '保存',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.teal,
                ),
              ),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // 智能添加按钮（仅新增时显示）
              if (widget.food == null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: FilledButton.tonalIcon(
                    onPressed: _isAnalyzing ? null : _showSmartPicker,
                    icon: _isAnalyzing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.auto_awesome),
                    label: Text(_isAnalyzing ? '识别中...' : '智能添加'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                    ),
                  ),
                ),

              // 图片选择区域
              GestureDetector(
                onTap: _showImagePicker,
                child: Container(
                  height: 180,
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey[300]!, width: 2),
                  ),
                  child: _imagePath != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: CachedNetworkImage(
                            imageUrl: _getImageUrl(_imagePath!),
                            fit: BoxFit.cover,
                            placeholder: (context, url) => const Center(
                              child: CircularProgressIndicator(),
                            ),
                            errorWidget: (context, url, error) =>
                                const Icon(Icons.error),
                          ),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_a_photo_outlined,
                              size: 48,
                              color: Colors.grey[600],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              '点击上传食物图片',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              _buildSection(
                title: '基本信息',
                icon: Icons.info_outline,
                children: [
                  _buildTextField('name', '食物名称*', required: true),
                  _buildTextField('alias', '别名 (逗号分隔)'),
                  _buildTextField('description', '详细描述', maxLines: 3),
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          'serving_size',
                          '份量大小',
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildTextField('serving_unit', '单位 (g/ml)'),
                      ),
                    ],
                  ),
                  _buildTextField('barcode', '条形码'),
                ],
              ),
              _buildSection(
                title: '核心营养 (每100g/份)',
                icon: Icons.bolt,
                children: [
                  _buildTextField(
                    'energy',
                    '能量 (kcal)',
                    keyboardType: TextInputType.number,
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          'protein',
                          '蛋白质 (g)',
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildTextField(
                          'carbohydrate',
                          '碳水 (g)',
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          'fat',
                          '脂肪 (g)',
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildTextField(
                          'water',
                          '水分 (g)',
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          'fiber',
                          '纤维 (g)',
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildTextField(
                          'ash',
                          '灰分 (g)',
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              _buildSection(
                title: '维生素',
                icon: Icons.eco_outlined,
                children: [
                  _buildResponsiveGrid(
                    [
                      'vitamin_a',
                      'vitamin_c',
                      'vitamin_e',
                      'vitamin_b1',
                      'vitamin_b2',
                      'niacin',
                      'carotene',
                      'retinol_eq',
                    ],
                    {
                      'vitamin_a': 'VA (μg)',
                      'vitamin_c': 'VC (mg)',
                      'vitamin_e': 'VE (mg)',
                      'vitamin_b1': 'VB1 (mg)',
                      'vitamin_b2': 'VB2 (mg)',
                      'niacin': '烟酸 (mg)',
                      'carotene': '胡萝卜素 (μg)',
                      'retinol_eq': '视黄醇当量 (μg)',
                    },
                  ),
                ],
              ),
              _buildSection(
                title: '矿物质',
                icon: Icons.fact_check_outlined,
                children: [
                  _buildResponsiveGrid(
                    [
                      'calcium',
                      'iron',
                      'zinc',
                      'selenium',
                      'magnesium',
                      'potassium',
                      'sodium',
                      'manganese',
                      'copper',
                      'phosphorus',
                    ],
                    {
                      'calcium': '钙 (mg)',
                      'iron': '铁 (mg)',
                      'zinc': '锌 (mg)',
                      'selenium': '硒 (μg)',
                      'magnesium': '镁 (mg)',
                      'potassium': '钾 (mg)',
                      'sodium': '钠 (mg)',
                      'manganese': '锰 (mg)',
                      'copper': '铜 (mg)',
                      'phosphorus': '磷 (mg)',
                    },
                  ),
                ],
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: Colors.teal),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.teal,
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Divider(height: 1),
          ),
          ...children,
        ],
      ),
    );
  }

  Widget _buildTextField(
    String key,
    String label, {
    bool required = false,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextFormField(
        controller: _controllers[key],
        keyboardType: keyboardType,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: Colors.grey[600], fontSize: 14),
          filled: true,
          fillColor: Colors.grey[50],
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
        validator: (value) {
          if (required && (value == null || value.trim().isEmpty)) {
            return '请输入$label';
          }
          if (keyboardType == TextInputType.number &&
              value != null &&
              value.isNotEmpty) {
            if (double.tryParse(value) == null) return '请输入有效数字';
          }
          return null;
        },
      ),
    );
  }

  Widget _buildResponsiveGrid(List<String> keys, Map<String, String> labels) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        childAspectRatio: 2.2,
      ),
      itemCount: keys.length,
      itemBuilder: (context, index) {
        final key = keys[index];
        return _buildTextField(
          key,
          labels[key]!,
          keyboardType: TextInputType.number,
        );
      },
    );
  }
}
