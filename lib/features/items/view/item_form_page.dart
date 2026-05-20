import 'dart:async';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:jia/core/api/api_client.dart';
import 'package:jia/core/api/api_endpoints.dart';
import 'package:jia/core/constants/status_constants.dart';
import 'package:jia/features/items/data/models/item.dart';
import 'package:jia/features/items/data/repositories/api_items_repository.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

/// 物品表单页面
class ItemFormPage extends StatefulWidget {
  /// 创建表单页面
  const ItemFormPage({super.key, this.item});

  /// 编辑的物品（为空表示新增）
  final Item? item;

  @override
  State<ItemFormPage> createState() => _ItemFormPageState();
}

class _ItemFormPageState extends State<ItemFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _repository = ApiItemsRepository();

  late TextEditingController _nameController;
  late TextEditingController _categoryController;
  late TextEditingController _quantityController;
  late TextEditingController _standardQuantityController;
  late TextEditingController _consumeDaysController;
  late TextEditingController _expireDateController;
  late TextEditingController _descriptionController;
  late TextEditingController _locationController;
  late TextEditingController _acquiredDateController;
  late TextEditingController _priceController;
  late TextEditingController _notesController;

  String? _imagePath;
  final ImagePicker _picker = ImagePicker();
  bool _isSaving = false;
  bool _isAnalyzing = false;

  // 语音识别
  final stt.SpeechToText _speech = stt.SpeechToText();

  final List<String> _defaultCategories = [
    '衣物',
    '电子产品',
    '书籍',
    '厨具',
    '家具',
    '日用品',
    '食品',
    '药品',
    '杂物',
  ];

  bool get isEditing => widget.item != null;

  String get _calculatedStatus {
    final quantity = int.tryParse(_quantityController.text) ?? 0;
    final standardQuantity =
        int.tryParse(_standardQuantityController.text) ?? 1;
    return StatusConstants.calculate(quantity, standardQuantity);
  }

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.item?.name ?? '');
    _categoryController = TextEditingController(
      text: widget.item?.category ?? '',
    );
    _quantityController = TextEditingController(
      text: (widget.item?.quantity ?? 1).toString(),
    );
    _standardQuantityController = TextEditingController(
      text: (widget.item?.standardQuantity ?? 1).toString(),
    );
    _consumeDaysController = TextEditingController(
      text: widget.item?.consumeDays?.toString() ?? '',
    );
    _expireDateController = TextEditingController(
      text: widget.item?.expireDate ?? '',
    );
    _descriptionController = TextEditingController(
      text: widget.item?.description ?? '',
    );
    _locationController = TextEditingController(
      text: widget.item?.location ?? '',
    );
    _acquiredDateController = TextEditingController(
      text: widget.item?.acquiredDate ?? '',
    );
    _priceController = TextEditingController(
      text: widget.item?.price?.toString() ?? '',
    );
    _notesController = TextEditingController(text: widget.item?.notes ?? '');
    _imagePath = widget.item?.imagePath;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    _quantityController.dispose();
    _standardQuantityController.dispose();
    _consumeDaysController.dispose();
    _expireDateController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _acquiredDateController.dispose();
    _priceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(
    ImageSource source, {
    bool smartAnalyze = false,
  }) async {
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
            initAspectRatio: CropAspectRatioPreset.square,
            lockAspectRatio: false,
          ),
          IOSUiSettings(
            title: '裁剪图片',
            doneButtonTitle: '完成',
            cancelButtonTitle: '取消',
          ),
        ],
      );

      if (croppedFile != null) {
        setState(() {
          _isSaving = true;
          if (smartAnalyze) _isAnalyzing = true;
        });

        try {
          // 上传图片
          final imagePath = await _uploadImage(File(croppedFile.path));
          if (imagePath == null) {
            throw Exception('图片上传失败');
          }

          setState(() {
            _imagePath = imagePath;
          });

          // 智能识别模式
          if (smartAnalyze) {
            await _analyzeImage(imagePath);
          }
        } on Exception catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(smartAnalyze ? '智能识别失败: $e' : '图片上传失败: $e'),
              ),
            );
          }
        } finally {
          if (mounted) {
            setState(() {
              _isSaving = false;
              _isAnalyzing = false;
            });
          }
        }
      }
    }
  }

  /// 调用 AI 识别并填充表单
  Future<void> _analyzeImage(String imagePath) async {
    final imageUrl = _getImageUrl(imagePath);
    final response = await ApiClient().post<Map<String, dynamic>>(
      '${ApiEndpoints.copilotBase}/analyze-item',
      data: {'image_url': imageUrl},
    );

    if (!mounted) return;

    final data = response.data!;
    if (data['code'] == 200 && data['data'] != null) {
      final result = data['data'] as Map<String, dynamic>;

      setState(() {
        if (result['name'] != null) {
          _nameController.text = result['name'] as String;
        }
        if (result['category'] != null) {
          _categoryController.text = result['category'] as String;
        }
        if (result['description'] != null) {
          _descriptionController.text = result['description'] as String;
        }
        if (result['quantity'] != null) {
          _quantityController.text = result['quantity'].toString();
        }
        if (result['standard_quantity'] != null) {
          _standardQuantityController.text = result['standard_quantity']
              .toString();
        }
        if (result['consume_days'] != null) {
          _consumeDaysController.text = result['consume_days'].toString();
        }
        if (result['price'] != null) {
          _priceController.text = result['price'].toString();
        }
        if (result['expire_date'] != null) {
          _expireDateController.text = result['expire_date'] as String;
        }
        if (result['notes'] != null) {
          _notesController.text = result['notes'] as String;
        }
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
  }

  /// 开始语音识别
  Future<void> _startVoiceInput() async {
    // 初始化语音识别
    final available = await _speech.initialize(
      onError: (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('语音识别错误: ${error.errorMsg}')),
          );
        }
      },
    );

    if (!available) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('语音识别不可用，请检查权限或设备设置')),
        );
      }
      return;
    }

    if (!mounted) return;

    // 显示语音输入对话框
    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => _VoiceInputDialogContent(speech: _speech),
    );

    // 如果有语音识别结果，调用后端分析
    if (result != null && result.isNotEmpty && mounted) {
      await _analyzeText(result);
    }
  }

  /// 调用 AI 分析文本描述
  Future<void> _analyzeText(String text) async {
    setState(() => _isAnalyzing = true);

    try {
      final response = await ApiClient().post<Map<String, dynamic>>(
        '${ApiEndpoints.copilotBase}/analyze-item',
        data: {'text': text},
      );

      final data = response.data!;
      if (data['code'] == 200 && data['data'] != null) {
        final result = data['data'] as Map<String, dynamic>;
        _fillFormFromResult(result);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('语音识别完成，请检查并补充信息'),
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
      if (mounted) {
        setState(() => _isAnalyzing = false);
      }
    }
  }

  /// 从识别结果填充表单
  void _fillFormFromResult(Map<String, dynamic> result) {
    setState(() {
      if (result['name'] != null) {
        _nameController.text = result['name'] as String;
      }
      if (result['category'] != null) {
        _categoryController.text = result['category'] as String;
      }
      if (result['description'] != null) {
        _descriptionController.text = result['description'] as String;
      }
      if (result['quantity'] != null) {
        _quantityController.text = result['quantity'].toString();
      }
      if (result['standard_quantity'] != null) {
        _standardQuantityController.text = result['standard_quantity']
            .toString();
      }
      if (result['consume_days'] != null) {
        _consumeDaysController.text = result['consume_days'].toString();
      }
      if (result['price'] != null) {
        _priceController.text = result['price'].toString();
      }
      if (result['expire_date'] != null) {
        _expireDateController.text = result['expire_date'] as String;
      }
      if (result['notes'] != null) {
        _notesController.text = result['notes'] as String;
      }
    });
  }

  Future<String?> _uploadImage(File file) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        file.path,
        filename: file.path.split('/').last,
      ),
    });

    final response = await ApiClient().post<Map<String, dynamic>>(
      '${ApiEndpoints.fileUpload}?folder=jia/item',
      data: formData,
    );

    final data = response.data!;
    if (data['code'] == 200 && data['data'] != null) {
      final fullUrl = (data['data'] as Map<String, dynamic>)['url'] as String;
      // 提取相对路径，如 jia/item/xxx.jpg
      final match = RegExp(r'/static/upload/(.+)$').firstMatch(fullUrl);
      if (match != null) {
        return match.group(1);
      }
      return fullUrl;
    }
    throw Exception(data['msg'] ?? '上传失败');
  }

  /// 获取图片完整 URL
  String _getImageUrl(String path) {
    if (path.startsWith('http')) {
      return path;
    }
    // 相对路径转完整 URL
    return '${ApiEndpoints.baseUrl}/static/upload/$path';
  }

  Future<void> _pickDate(TextEditingController controller) async {
    final now = DateTime.now();
    final initialDate = controller.text.isNotEmpty
        ? DateTime.tryParse(controller.text) ?? now
        : now;

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      setState(() {
        controller.text =
            '${picked.year}-'
            '${picked.month.toString().padLeft(2, '0')}-'
            '${picked.day.toString().padLeft(2, '0')}';
      });
    }
  }

  void _showImagePicker({bool smartMode = false}) {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        builder: (context) => SafeArea(
          child: Wrap(
            children: [
              if (smartMode) ...[
                // 智能识别模式的标题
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
                        '智能添加 - AI 自动识别物品',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(),
              ],
              ListTile(
                leading: const Icon(Icons.photo_camera),
                title: Text(smartMode ? '拍照识别' : '拍照'),
                subtitle: smartMode ? const Text('拍摄物品，AI 自动填写信息') : null,
                onTap: () {
                  Navigator.pop(context);
                  unawaited(
                    _pickImage(
                      ImageSource.camera,
                      smartAnalyze: smartMode,
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: Text(smartMode ? '相册识别' : '从相册选择'),
                subtitle: smartMode ? const Text('选择图片，AI 自动填写信息') : null,
                onTap: () {
                  Navigator.pop(context);
                  unawaited(
                    _pickImage(
                      ImageSource.gallery,
                      smartAnalyze: smartMode,
                    ),
                  );
                },
              ),
              if (smartMode)
                ListTile(
                  leading: const Icon(Icons.mic),
                  title: const Text('语音描述'),
                  subtitle: const Text('说出物品信息，AI 自动填写'),
                  onTap: () {
                    Navigator.pop(context);
                    unawaited(_startVoiceInput());
                  },
                ),
              if (_imagePath != null && !smartMode)
                ListTile(
                  leading: const Icon(Icons.delete, color: Colors.red),
                  title: const Text(
                    '删除图片',
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() {
                      _imagePath = null;
                    });
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isSaving) return;

    setState(() => _isSaving = true);

    try {
      final item = Item(
        id: widget.item?.id,
        name: _nameController.text.trim(),
        category: _categoryController.text.trim().isEmpty
            ? null
            : _categoryController.text.trim(),
        quantity: int.tryParse(_quantityController.text) ?? 1,
        standardQuantity: int.tryParse(_standardQuantityController.text) ?? 1,
        consumeDays: int.tryParse(_consumeDaysController.text),
        expireDate: _expireDateController.text.trim().isEmpty
            ? null
            : _expireDateController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        location: _locationController.text.trim().isEmpty
            ? null
            : _locationController.text.trim(),
        acquiredDate: _acquiredDateController.text.trim().isEmpty
            ? null
            : _acquiredDateController.text.trim(),
        price: double.tryParse(_priceController.text),
        imagePath: _imagePath,
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
        createdAt: widget.item?.createdAt,
      );

      if (isEditing) {
        await _repository.update(item);
      } else {
        await _repository.insert(item);
      }

      if (mounted) {
        context.pop(true);
      }
    } on Exception catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('保存失败: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = StatusConstants.getColor(_calculatedStatus);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? '编辑物品' : '添加物品'),
        backgroundColor: colorScheme.inversePrimary,
        actions: [
          TextButton(
            onPressed: () => unawaited(_save()),
            child: const Text('保存'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            // 智能添加按钮（仅新增时显示）
            if (!isEditing)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: FilledButton.tonalIcon(
                  onPressed: _isAnalyzing
                      ? null
                      : () => _showImagePicker(smartMode: true),
                  icon: _isAnalyzing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.auto_awesome),
                  label: Text(_isAnalyzing ? '识别中...' : '智能添加'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                  ),
                ),
              ),

            // 图片区域
            GestureDetector(
              onTap: _showImagePicker,
              child: Container(
                height: 160,
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: colorScheme.outlineVariant,
                    width: 1.5,
                  ),
                ),
                child: _imagePath != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(11),
                        child: _imagePath!.startsWith('/')
                            ? Image.file(
                                File(_imagePath!),
                                fit: BoxFit.cover,
                                width: double.infinity,
                              )
                            : CachedNetworkImage(
                                imageUrl: _getImageUrl(_imagePath!),
                                fit: BoxFit.cover,
                                width: double.infinity,
                                placeholder: (context, url) => const Center(
                                  child: CircularProgressIndicator(),
                                ),
                                errorWidget: (context, url, error) =>
                                    const Center(
                                      child: Icon(
                                        Icons.error,
                                        color: Colors.red,
                                      ),
                                    ),
                              ),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_a_photo_outlined,
                            size: 36,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '点击添加图片',
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 16),

            // 基本信息
            _buildSectionCard(
              context,
              title: '基本信息',
              icon: Icons.info_outline,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: '物品名称 *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return '请输入物品名称';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Autocomplete<String>(
                  initialValue: TextEditingValue(
                    text: _categoryController.text,
                  ),
                  optionsBuilder: (textEditingValue) {
                    if (textEditingValue.text.isEmpty) {
                      return _defaultCategories;
                    }
                    return _defaultCategories.where(
                      (option) => option.contains(textEditingValue.text),
                    );
                  },
                  onSelected: (selection) {
                    _categoryController.text = selection;
                  },
                  fieldViewBuilder:
                      (context, controller, focusNode, onFieldSubmitted) {
                        controller
                          ..text = _categoryController.text
                          ..addListener(() {
                            _categoryController.text = controller.text;
                          });
                        return TextFormField(
                          controller: controller,
                          focusNode: focusNode,
                          decoration: const InputDecoration(
                            labelText: '分类',
                            border: OutlineInputBorder(),
                            hintText: '如：衣物、电子产品、书籍...',
                          ),
                        );
                      },
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 数量与状态
            _buildSectionCard(
              context,
              title: '数量与状态',
              icon: Icons.inventory_2_outlined,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _quantityController,
                        decoration: const InputDecoration(
                          labelText: '现有数量',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _standardQuantityController,
                        decoration: const InputDecoration(
                          labelText: '标准数量',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: statusColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '状态: $_calculatedStatus',
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${_quantityController.text} / ${_standardQuantityController.text}',
                        style: TextStyle(
                          color: colorScheme.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 时效管理
            _buildSectionCard(
              context,
              title: '时效管理',
              icon: Icons.schedule_outlined,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _consumeDaysController,
                        decoration: const InputDecoration(
                          labelText: '消耗周期(天)',
                          border: OutlineInputBorder(),
                          hintText: '如：30',
                        ),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _expireDateController,
                        readOnly: true,
                        onTap: () => _pickDate(_expireDateController),
                        decoration: InputDecoration(
                          labelText: '保质期',
                          border: const OutlineInputBorder(),
                          hintText: '点击选择',
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.event, size: 20),
                            onPressed: () => _pickDate(_expireDateController),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 位置与购买
            _buildSectionCard(
              context,
              title: '位置与购买',
              icon: Icons.place_outlined,
              children: [
                TextFormField(
                  controller: _locationController,
                  decoration: const InputDecoration(
                    labelText: '存放位置',
                    border: OutlineInputBorder(),
                    hintText: '如：卧室衣柜、书房抽屉...',
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _acquiredDateController,
                        readOnly: true,
                        onTap: () => _pickDate(_acquiredDateController),
                        decoration: InputDecoration(
                          labelText: '购入时间',
                          border: const OutlineInputBorder(),
                          hintText: '点击选择',
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.calendar_today, size: 20),
                            onPressed: () => _pickDate(_acquiredDateController),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _priceController,
                        decoration: const InputDecoration(
                          labelText: '价格',
                          border: OutlineInputBorder(),
                          prefixText: '¥ ',
                        ),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 详细描述
            _buildSectionCard(
              context,
              title: '详细描述',
              icon: Icons.description_outlined,
              children: [
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(
                    labelText: '简要描述',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesController,
                  decoration: const InputDecoration(
                    labelText: '备注',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
              ],
            ),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// 语音输入对话框内容
class _VoiceInputDialogContent extends StatefulWidget {
  const _VoiceInputDialogContent({required this.speech});

  final stt.SpeechToText speech;

  @override
  State<_VoiceInputDialogContent> createState() =>
      _VoiceInputDialogContentState();
}

class _VoiceInputDialogContentState extends State<_VoiceInputDialogContent> {
  bool _isListening = false;
  String _recognizedText = '';

  @override
  void initState() {
    super.initState();
    unawaited(_startListening());
  }

  @override
  void dispose() {
    unawaited(widget.speech.stop());
    super.dispose();
  }

  Future<void> _startListening() async {
    setState(() {
      _isListening = true;
      _recognizedText = '';
    });

    await widget.speech.listen(
      onResult: (result) {
        setState(() {
          _recognizedText = result.recognizedWords;
        });
      },
      localeId: 'zh_CN',
    );
  }

  Future<void> _stopListening() async {
    await widget.speech.stop();
    setState(() => _isListening = false);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          Icon(
            _isListening ? Icons.mic : Icons.mic_off,
            color: _isListening ? Colors.red : Colors.grey,
          ),
          const SizedBox(width: 8),
          Text(_isListening ? '正在聆听...' : '语音输入'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            '请描述物品，例如：\n"一个黑色的小米充电宝，20000毫安，花了99块钱"',
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            constraints: const BoxConstraints(minHeight: 80),
            child: Center(
              child: Text(
                _recognizedText.isEmpty
                    ? (_isListening ? '请开始说话...' : '未识别到内容')
                    : _recognizedText,
                style: TextStyle(
                  fontSize: 16,
                  color: _recognizedText.isEmpty ? Colors.grey : Colors.black87,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (_isListening)
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.red.withValues(alpha: 0.1),
              ),
              child: const Center(
                child: Icon(Icons.mic, size: 32, color: Colors.red),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            unawaited(_stopListening());
            Navigator.pop(context);
          },
          child: const Text('取消'),
        ),
        if (_isListening)
          FilledButton.icon(
            onPressed: () async {
              await _stopListening();
            },
            icon: const Icon(Icons.stop),
            label: const Text('停止'),
          )
        else
          FilledButton(
            onPressed: _recognizedText.isNotEmpty
                ? () => Navigator.pop(context, _recognizedText)
                : null,
            child: const Text('确认'),
          ),
      ],
    );
  }
}
