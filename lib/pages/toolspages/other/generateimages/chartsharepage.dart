import 'dart:convert';
import 'dart:developer';
import 'dart:ui' as ui;

import 'package:chusearchsong_flutter/function/request.dart';
import 'package:chusearchsong_flutter/function/writeandreadfun.dart';
import 'package:chusearchsong_flutter/function/searchfun/search.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:image/image.dart' as img;

class Chartsharepage extends StatefulWidget {
  const Chartsharepage({super.key});

  @override
  State<Chartsharepage> createState() => _ChartsharepageState();
}

class _ChartsharepageState extends State<Chartsharepage> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _globalKey = GlobalKey();

  Map<String, dynamic> songsData = {};
  Map<String, dynamic> aliasData = {};
  bool readWarning = false;
  int row = 3;
  int column = 3;
  List titlesFontSize = [25.0, 18.0, 18.0, 18.0];
  List tablecontent = [];
  List<Widget> table = [];
  List tablecontentColors = [];
  List tablecontentFontSize = [];
  List tablecontentBackground = [];
  List tablecontentImages = [];
  List tablecontentImagesSize = [];
  List tablecontentImagesContainerColor = [];
  double containerWidth = 100;
  double containerHeight = 100;
  double paddingLeft = 5;
  double paddingTop = 5;
  double paddingRight = 5;
  double paddingBottom = 5;
  double borderWidth = 1;
  String title = '谱面分享';
  String subtitle = '';
  String tabulator = '制表人：';
  String formfiller = '';
  List titleColorList = [
    Colors.black.toARGB32(),
    Colors.black.toARGB32(),
    Colors.black.toARGB32(),
    Colors.black.toARGB32(),
  ];

  late final TextEditingController _titleController;
  late final TextEditingController _subtitleController;
  late final TextEditingController _tabulatorController;
  late final TextEditingController _formfillerController;
  late final TextEditingController _rowController;
  late final TextEditingController _columnController;
  late final TextEditingController _containerWidthController;
  late final TextEditingController _containerHeightController;
  late final TextEditingController _paddingLeftController;
  late final TextEditingController _paddingRightController;
  late final TextEditingController _paddingTopController;
  late final TextEditingController _paddingBottomController;

  Future<ui.Image?> captureWidget(GlobalKey key) async {
    final boundary =
        key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return null;
    return await boundary.toImage(pixelRatio: 1.0);
  }

  Future<void> _update() async {
    try {
      if (readWarning == false && row >= 100 || column >= 100) {
        final result = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('警告'),
            content: const Text('数值过大，卡死我不负责，点 取消 还能反悔'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('确定'),
              ),
            ],
          ),
        );
        if (result != true) return;
        if (result == true) readWarning = true;
      }
      // tablecontent.clear();
      List<Widget> table2 = [];
      List<Widget> result = [];
      int oldtablecontentlength = tablecontent.length;

      if (row == 0 || column == 0) return;
      if (tablecontent.length < row * column) {
        for (var i = 0; i < row * column - oldtablecontentlength; i++) {
          tablecontent.add(i);
          tablecontentColors.add(Colors.black.toARGB32());
          tablecontentFontSize.add(18);
          tablecontentBackground.add(Colors.white.toARGB32());
          tablecontentImages.add(Uint8List(0));
          tablecontentImagesSize.add([60.0, 60.0]);
          tablecontentImagesContainerColor.add(Colors.transparent.toARGB32());
        }
      }
      for (var i = 0; i < row * column + 1; i++) {
        final idx = i;
        if (idx == 0) {
          table2.add(
            Row(
              children: [
                Column(
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                        color: Color(titleColorList[0]),
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(color: Color(titleColorList[1])),
                    ),
                  ],
                ),
                SizedBox(width: 15),
                Column(
                  children: [
                    Text(
                      tabulator,
                      style: TextStyle(
                        // fontSize: 25,
                        // fontWeight: FontWeight.bold,
                        color: Color(titleColorList[2]),
                      ),
                    ),
                    Text(
                      formfiller,
                      style: TextStyle(color: Color(titleColorList[3])),
                    ),
                  ],
                ),
              ],
            ),
          );
          continue;
        }
        result.add(
          InkWell(
            onTap: () async {
              try {
                int colorint = tablecontentColors[idx - 1];
                double fontsize = tablecontentFontSize[idx - 1].toDouble();
                int backgroundcolor = tablecontentBackground[idx - 1];
                Uint8List? selectImage = tablecontentImages[idx - 1];
                int containerColor = tablecontentImagesContainerColor[idx - 1];
                await showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    scrollable: true,
                    title: Text('输入内容'),
                    content: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                initialValue: tablecontent[idx - 1].toString(),
                                autofocus: true,
                                maxLines: null,
                                onChanged: (v) =>
                                    tablecontent[idx - 1] = v, // 边输入边记录
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Text('字体大小'),
                            Expanded(
                              child: TextFormField(
                                initialValue: tablecontentFontSize[idx - 1]
                                    .toString(),
                                onChanged: (value) {
                                  if (double.tryParse(value) != null) {
                                    fontsize = double.parse(value);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Text('字体颜色：'),
                            ClipRRect(
                              borderRadius: BorderRadiusGeometry.all(
                                Radius.circular(15),
                              ),
                              child: InkWell(
                                onTap: () async {
                                  showDialog(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      scrollable: true,
                                      title: Text('选择颜色'),
                                      content: ColorPicker(
                                        pickerColor: Color(colorint),
                                        onColorChanged: (value) =>
                                            colorint = value.toARGB32(),
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () {
                                            Navigator.of(context).pop();
                                            return;
                                          },
                                          child: Text('取消'),
                                        ),
                                        TextButton(
                                          onPressed: () {
                                            // tablecontent[i] = 'test';
                                            Navigator.of(context).pop();

                                            // _update();
                                          },
                                          child: Text('确定'),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: SweepGradient(
                                      colors: [
                                        Colors.red,
                                        Colors.orange,
                                        Colors.yellow,
                                        Colors.green,
                                        Colors.cyan,
                                        Colors.blue,
                                        Colors.purple,
                                        Colors.pink,
                                      ],
                                    ),
                                  ),
                                  height: 40,
                                  width: 40,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Text('背景颜色：'),
                            ClipRRect(
                              borderRadius: BorderRadiusGeometry.all(
                                Radius.circular(15),
                              ),
                              child: InkWell(
                                onTap: () async {
                                  showDialog(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      scrollable: true,
                                      title: Text('选择颜色'),
                                      content: ColorPicker(
                                        pickerColor: Color(backgroundcolor),
                                        onColorChanged: (value) =>
                                            backgroundcolor = value.toARGB32(),
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () {
                                            Navigator.of(context).pop();
                                            return;
                                          },
                                          child: Text('取消'),
                                        ),
                                        TextButton(
                                          onPressed: () {
                                            // tablecontent[i] = 'test';
                                            Navigator.of(context).pop();

                                            // _update();
                                          },
                                          child: Text('确定'),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: SweepGradient(
                                      colors: [
                                        Colors.red,
                                        Colors.orange,
                                        Colors.yellow,
                                        Colors.green,
                                        Colors.cyan,
                                        Colors.blue,
                                        Colors.purple,
                                        Colors.pink,
                                      ],
                                    ),
                                  ),
                                  height: 40,
                                  width: 40,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            TextButton(
                              onPressed: () async {
                                List<Widget> resultchildren = [];

                                await showModalBottomSheet(
                                  context: context,
                                  builder: (context) => StatefulBuilder(
                                    builder: (context, setState) {
                                      return Padding(
                                        padding: EdgeInsetsGeometry.all(8),
                                        child: Column(
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: TextFormField(
                                                    decoration: InputDecoration(
                                                      hintText:
                                                          "歌名，落雪id，曲师，谱师，别名...",
                                                    ),
                                                    onChanged: (value) async {
                                                      try {
                                                        Map<String, dynamic>
                                                        songresultMap =
                                                            await filter(
                                                              songsData,
                                                              aliasData,
                                                              [],
                                                              [],
                                                              value,
                                                              ["-1"],
                                                              ["-1"],
                                                              "-1",
                                                              "-1",
                                                              "-1",
                                                              null,
                                                              null,
                                                              true,
                                                              null,
                                                              null,
                                                              null,
                                                              -1,
                                                              null,
                                                              null,
                                                            );
                                                        if (!context.mounted) {
                                                          return;
                                                        }

                                                        List<Widget>
                                                        resultchildren1 = await search(
                                                          songsData: songsData,
                                                          songresultMap:
                                                              songresultMap,
                                                          context: context,
                                                          issearch: false,
                                                          chartsharepagefun: (p0) async {
                                                            showDialog(
                                                              context: context,
                                                              builder: (context) =>
                                                                  CircularProgressIndicator(),
                                                            );
                                                            final bytes =
                                                                await requestSongJacket(
                                                                  p0,
                                                                );
                                                            selectImage = bytes;
                                                            if (!context
                                                                .mounted) {
                                                              return;
                                                            }
                                                            Navigator.of(
                                                              context,
                                                            ).pop();
                                                            Navigator.of(
                                                              context,
                                                            ).pop();
                                                          },
                                                        );
                                                        setState(() {
                                                          resultchildren =
                                                              resultchildren1;
                                                        });
                                                      } catch (e) {
                                                        log("$e");
                                                      }
                                                    },
                                                  ),
                                                ),
                                              ],
                                            ),
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: TextButton(
                                                    onPressed: () async {
                                                      final result =
                                                          await FilePicker.pickFiles(
                                                            dialogTitle:
                                                                "选择本地图片",
                                                            withData: true,
                                                            allowMultiple:
                                                                false,
                                                            type:
                                                                FileType.image,
                                                          );
                                                      if (result == null ||
                                                          result
                                                              .files
                                                              .isEmpty) {
                                                        return;
                                                      }

                                                      final bytes = result
                                                          .files
                                                          .first
                                                          .bytes;
                                                      if (bytes == null) return;
                                                      selectImage = bytes;
                                                      if (!context.mounted) {
                                                        return;
                                                      }
                                                      Navigator.pop(context);
                                                    },
                                                    child: Text('选择本地图片'),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            Expanded(
                                              child: ListView(
                                                children: resultchildren,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                );
                              },
                              child: Text('图片选择'),
                            ),
                            TextButton(
                              onPressed: () {
                                tablecontentImages[idx - 1] = Uint8List(0);
                              },
                              child: Text('图片删除'),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Text("宽"),
                            Expanded(
                              child: TextFormField(
                                initialValue: tablecontentImagesSize[idx - 1][0]
                                    .toString(),
                                onChanged: (value) {
                                  if (double.tryParse(value) != null) {
                                    tablecontentImagesSize[idx - 1][0] =
                                        double.parse(value);
                                  }
                                },
                              ),
                            ),
                            Text("高"),
                            Expanded(
                              child: TextFormField(
                                initialValue: tablecontentImagesSize[idx - 1][1]
                                    .toString(),
                                onChanged: (value) {
                                  if (double.tryParse(value) != null) {
                                    tablecontentImagesSize[idx - 1][1] =
                                        double.parse(value);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: TextButton(
                                onPressed: () async {
                                  showDialog(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      title: Text('选择颜色'),
                                      scrollable: true,
                                      content: ColorPicker(
                                        pickerColor: Color(containerColor),
                                        onColorChanged: (v) =>
                                            containerColor = v.toARGB32(),
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context),
                                          child: const Text('取消'),
                                        ),
                                        TextButton(
                                          onPressed: () {
                                            Navigator.pop(context);
                                          },
                                          child: const Text('确定'),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                                child: Text("边框颜色"),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    actions: [
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                          return;
                        },
                        child: Text('取消'),
                      ),
                      TextButton(
                        onPressed: () {
                          // tablecontent[i] = 'test';
                          tablecontentColors[idx - 1] = colorint;
                          tablecontentFontSize[idx - 1] = fontsize;
                          tablecontentBackground[idx - 1] = backgroundcolor;
                          tablecontentImages[idx - 1] =
                              selectImage ?? Uint8List(0);
                          tablecontentImagesContainerColor[idx - 1] =
                              containerColor;
                          Navigator.of(context).pop();
                          _update();
                        },
                        child: Text('确定'),
                      ),
                    ],
                  ),
                );
                await _update();
              } catch (e, s) {
                log('$e\n$s');
                if (!mounted) return;
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('错误 $e\n$s')));
                return;
              }
            },
            child: Container(
              width: containerWidth,
              height: containerHeight,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.black, width: borderWidth),
                color: Color(tablecontentBackground[idx - 1]),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    color: Color(tablecontentImagesContainerColor[idx - 1]),
                    padding: EdgeInsets.all(3),
                    child: tablecontentImages[idx - 1].isEmpty
                        ? const SizedBox.shrink()
                        : Image.memory(
                            tablecontentImages[idx - 1],
                            width: tablecontentImagesSize[idx - 1][0]
                                .toDouble(),
                            height: tablecontentImagesSize[idx - 1][1]
                                .toDouble(),
                            fit: BoxFit.fill,
                          ),
                  ),
                  Text(
                    (tablecontent[idx - 1]).toString(),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(tablecontentColors[idx - 1]),
                      fontSize: tablecontentFontSize[idx - 1].toDouble(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        if (i % row == 0) {
          table2.add(Row(children: result));
          result = [];
        }
      }

      setState(() {
        table = table2;
      });
    } catch (e, s) {
      log('$e\n$s');
      setState(() {
        table = [Text('错误：$e\n$s')];
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: title);
    _subtitleController = TextEditingController(text: subtitle);
    _tabulatorController = TextEditingController(text: tabulator);
    _formfillerController = TextEditingController(text: formfiller);
    _rowController = TextEditingController(text: row.toString());
    _columnController = TextEditingController(text: column.toString());
    _containerWidthController = TextEditingController(
      text: containerWidth.toString(),
    );
    _containerHeightController = TextEditingController(
      text: containerHeight.toString(),
    );
    _paddingLeftController = TextEditingController(
      text: paddingLeft.toString(),
    );
    _paddingRightController = TextEditingController(
      text: paddingRight.toString(),
    );
    _paddingTopController = TextEditingController(text: paddingTop.toString());
    _paddingBottomController = TextEditingController(
      text: paddingBottom.toString(),
    );
    _update();
    songsData = SongDataStore.instance.songsData;
    aliasData = SongDataStore.instance.aliasData;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _subtitleController.dispose();
    _tabulatorController.dispose();
    _formfillerController.dispose();
    _rowController.dispose();
    _columnController.dispose();
    _containerWidthController.dispose();
    _containerHeightController.dispose();
    _paddingLeftController.dispose();
    _paddingRightController.dispose();
    _paddingTopController.dispose();
    _paddingBottomController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('图片生成')),
      body: Scrollbar(
        controller: _scrollController,
        child: SingleChildScrollView(
          controller: _scrollController,
          child: Column(
            children: [
              SizedBox(
                height: 350,
                child: InteractiveViewer(
                  maxScale: 3.0,
                  minScale: 0.1,
                  boundaryMargin: EdgeInsets.all(double.infinity),
                  constrained: false,
                  child: RepaintBoundary(
                    key: _globalKey,
                    child: Container(
                      color: Colors.white,
                      child: Padding(
                        padding: EdgeInsetsGeometry.only(
                          left: paddingLeft,
                          right: paddingRight,
                          bottom: paddingBottom,
                          top: paddingTop,
                        ),
                        child: Column(children: table),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildConfigSectionHeader(context),
                    const SizedBox(height: 14),
                    _buildConfigCard(
                      context,
                      icon: Icons.bolt_rounded,
                      title: '快捷操作',
                      subtitle: '按钮会立即刷新预览',
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _update(),
                                icon: const Icon(
                                  Icons.refresh_rounded,
                                  size: 18,
                                ),
                                label: const Text('更新图片'),
                                style: _configOutlinedButtonStyle(context),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  final children = [
                                    _buildSelectWidget(
                                      context,
                                      '字体大小',
                                      tablecontentFontSize,
                                      _update,
                                    ),
                                    _buildColorSelectWidget(
                                      context,
                                      '字体颜色',
                                      tablecontentColors,
                                      _update,
                                    ),
                                    _buildColorSelectWidget(
                                      context,
                                      '背景颜色',
                                      tablecontentBackground,
                                      _update,
                                    ),
                                  ];
                                  showDialog(
                                    context: context,
                                    builder: (context) =>
                                        SimpleDialog(children: children),
                                  );
                                },
                                icon: const Icon(Icons.tune_rounded, size: 18),
                                label: const Text('一键设置'),
                                style: _configOutlinedButtonStyle(context),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () async {
                              try {
                                // if (kIsWeb) {
                                //   ScaffoldMessenger.of(
                                //     context,
                                //   ).showSnackBar(SnackBar(content: Text('网页不支持分享')));
                                //   return;
                                // }
                                showDialog(
                                  context: context,
                                  builder: (context) => SizedBox(
                                    height: 50,
                                    width: 50,
                                    child: CircularProgressIndicator(),
                                  ),
                                );
                                final image = await captureWidget(_globalKey);
                                if (image == null) return;
                                final byteData = await image.toByteData(
                                  format: ui.ImageByteFormat.rawStraightRgba,
                                );
                                if (byteData == null) return;

                                final decoded = img.Image.fromBytes(
                                  width: image.width,
                                  height: image.height,
                                  bytes: byteData.buffer,
                                  numChannels: 4,
                                );

                                Map<String, dynamic> config =
                                    await (await ReadData.create())
                                        .readConfig();
                                late Uint8List? imageBytes;
                                switch (config['generatesettings']?['preferredformat']) {
                                  case '.jpg':
                                    imageBytes = img.encodeJpg(
                                      decoded,
                                      quality: 100,
                                    );
                                  case ".png":
                                    imageBytes = img.encodePng(decoded);
                                  case ".webp":
                                    imageBytes = img.encodeWebP(
                                      decoded,
                                      quality: 100,
                                    );
                                  default:
                                    imageBytes = img.encodePng(decoded);
                                }

                                // final path = await getApplicationSupportDirectory();
                                // if (!Directory('${path.path}/tmp').existsSync()) {
                                //   Directory('${path.path}/tmp').create(recursive: true);
                                // }
                                // File(
                                //   '${path.path}/tmp/songinfoandscore.png',
                                // ).writeAsBytesSync(pngBytes!);
                                if (!context.mounted) return;

                                await FilePicker.saveFile(
                                  dialogTitle: '保存图片',
                                  fileName:
                                      'bingo${config['generatesettings']?['preferredformat'] ?? '.png'}',
                                  bytes: imageBytes,
                                  type: FileType.custom,
                                  allowedExtensions: [
                                    '${config['generatesettings']?['preferredformat'] ?? 'png'}',
                                  ],
                                );
                                if (!context.mounted) return;
                                Navigator.pop(context);
                              } catch (e, s) {
                                log('$e\n$s');
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('错误：$e\n$s')),
                                );
                                Navigator.pop(context);
                              }
                            },
                            icon: const Icon(Icons.download_rounded, size: 18),
                            label: const Text('保存图片'),
                            style: _configFilledButtonStyle(context),
                          ),
                        ),
                      ],
                    ),
                    _buildConfigCard(
                      context,
                      icon: Icons.title_rounded,
                      title: '标题信息',
                      subtitle: '标题、副标题、制表人与填表人',
                      children: [
                        _buildConfigField(
                          context,
                          label: '标题',
                          controller: _titleController,
                          onChanged: (value) {
                            title = value;
                            _update();
                          },
                          trailing: Row(
                            children: [
                              _buildTitleFontSizeInputWidget(
                                context,
                                () => _update(),
                                titlesFontSize,
                                0,
                              ),
                              _buildTitleColorPicker(
                                context,
                                () => _update(),
                                titleColorList,
                                0,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        _buildConfigField(
                          context,
                          label: '副标题',
                          controller: _subtitleController,
                          onChanged: (value) {
                            subtitle = value;
                            _update();
                          },
                          trailing: Row(
                            children: [
                              _buildTitleFontSizeInputWidget(
                                context,
                                () => _update(),
                                titlesFontSize,
                                1,
                              ),
                              _buildTitleColorPicker(
                                context,
                                () => _update(),
                                titleColorList,
                                1,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        _buildConfigField(
                          context,
                          label: '制表人',
                          controller: _tabulatorController,
                          onChanged: (value) {
                            tabulator = value;
                            _update();
                          },
                          trailing: Row(
                            children: [
                              _buildTitleFontSizeInputWidget(
                                context,
                                () => _update(),
                                titlesFontSize,
                                2,
                              ),
                              _buildTitleColorPicker(
                                context,
                                () => _update(),
                                titleColorList,
                                2,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        _buildConfigField(
                          context,
                          label: '填表人',
                          controller: _formfillerController,
                          onChanged: (value) {
                            formfiller = value;
                            _update();
                          },
                          trailing: _buildTitleColorPicker(
                            context,
                            () => _update(),
                            titleColorList,
                            3,
                          ),
                        ),
                      ],
                    ),
                    _buildConfigCard(
                      context,
                      icon: Icons.grid_view_rounded,
                      title: '表格尺寸',
                      subtitle: '行列数量与单元格大小',
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _buildConfigField(
                                context,
                                label: '表格宽（格）',
                                controller: _rowController,
                                onChanged: (value) {
                                  if (int.tryParse(value) != null) {
                                    row = int.parse(value);
                                  }
                                  _update();
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _buildConfigField(
                                context,
                                label: '表格高（格）',
                                controller: _columnController,
                                onChanged: (value) {
                                  if (int.tryParse(value) != null) {
                                    column = int.parse(value);
                                  }
                                  _update();
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _buildConfigField(
                                context,
                                label: '格子宽',
                                controller: _containerWidthController,
                                onChanged: (value) {
                                  if (double.tryParse(value) != null) {
                                    containerWidth = double.parse(value);
                                  }
                                  _update();
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _buildConfigField(
                                context,
                                label: '格子高',
                                controller: _containerHeightController,
                                onChanged: (value) {
                                  if (double.tryParse(value) != null) {
                                    containerHeight = double.parse(value);
                                  }
                                  _update();
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    _buildConfigCard(
                      context,
                      icon: Icons.space_bar_rounded,
                      title: '边距',
                      subtitle: '控制导出图片四周留白',
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _buildConfigField(
                                context,
                                label: '左边距',
                                controller: _paddingLeftController,
                                onChanged: (value) {
                                  if (double.tryParse(value) != null) {
                                    paddingLeft = double.parse(value);
                                  }
                                  _update();
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _buildConfigField(
                                context,
                                label: '右边距',
                                controller: _paddingRightController,
                                onChanged: (value) {
                                  if (double.tryParse(value) != null) {
                                    paddingRight = double.parse(value);
                                  }
                                  _update();
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _buildConfigField(
                                context,
                                label: '上边距',
                                controller: _paddingTopController,
                                onChanged: (value) {
                                  if (double.tryParse(value) != null) {
                                    paddingTop = double.parse(value);
                                  }
                                  _update();
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _buildConfigField(
                                context,
                                label: '下边距',
                                controller: _paddingBottomController,
                                onChanged: (value) {
                                  if (double.tryParse(value) != null) {
                                    paddingBottom = double.parse(value);
                                  }
                                  _update();
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    _buildConfigCard(
                      context,
                      icon: Icons.folder_rounded,
                      title: '配置文件',
                      subtitle: '导入或导出当前的全部设置',
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  try {
                                    final result = await FilePicker.pickFiles(
                                      type: FileType.custom,
                                      allowedExtensions: ['json'],
                                      withData: true,
                                    );
                                    if (result == null ||
                                        result.files.isEmpty) {
                                      return;
                                    }

                                    final Uint8List? bytes =
                                        result.files.first.bytes;
                                    if (bytes == null) return;
                                    final String content = utf8.decode(bytes);
                                    final Map<String, dynamic> data =
                                        jsonDecode(content)
                                            as Map<String, dynamic>;

                                    setState(() {
                                      // 文本
                                      title = data['title'] as String? ?? title;
                                      titlesFontSize =
                                          data['titlesFontSize'] as List? ??
                                          titlesFontSize;
                                      subtitle =
                                          data['subtitle'] as String? ??
                                          subtitle;
                                      tabulator =
                                          data['tabulator'] as String? ??
                                          tabulator;
                                      formfiller =
                                          data['formfiller'] as String? ??
                                          formfiller;

                                      // 四个标题颜色
                                      titleColorList[0] =
                                          data['titleColor'] as int? ??
                                          titleColorList[0];
                                      titleColorList[1] =
                                          data['formfillerColor'] as int? ??
                                          titleColorList[1];
                                      titleColorList[2] =
                                          data['tabulatorColor'] as int? ??
                                          titleColorList[2];
                                      titleColorList[3] =
                                          data['subtitleColor'] as int? ??
                                          titleColorList[3];

                                      // 列表
                                      tablecontent =
                                          data['tablecontent'] as List? ??
                                          tablecontent;
                                      tablecontentColors =
                                          data['tablecontentColors'] as List? ??
                                          tablecontentColors;
                                      tablecontentBackground =
                                          data['tablecontentBackground']
                                              as List? ??
                                          tablecontentBackground;
                                      tablecontentFontSize =
                                          data['tablecontentFontSize']
                                              as List? ??
                                          tablecontentFontSize;

                                      // 图片（JSON 数组 -> Uint8List）
                                      final rawImages =
                                          data['tablecontentImages'] as List?;
                                      if (rawImages != null) {
                                        tablecontentImages = rawImages
                                            .map(
                                              (e) => Uint8List.fromList(
                                                (e as List).cast<int>(),
                                              ),
                                            )
                                            .toList();
                                      }

                                      // 图片尺寸（[[宽, 高], ...]）
                                      final rawImageSizes =
                                          data['tablecontentImagesSize']
                                              as List?;
                                      if (rawImageSizes != null) {
                                        tablecontentImagesSize = rawImageSizes
                                            .map(
                                              (e) => (e as List)
                                                  .map(
                                                    (v) =>
                                                        (v as num).toDouble(),
                                                  )
                                                  .toList(),
                                            )
                                            .toList();
                                      }

                                      // 图片容器颜色
                                      tablecontentImagesContainerColor =
                                          data['tablecontentImagesContainerColor']
                                              as List? ??
                                          tablecontentImagesContainerColor;

                                      // 尺寸（double）
                                      paddingLeft =
                                          (data['paddingLeft'] as num?)
                                              ?.toDouble() ??
                                          paddingLeft;
                                      paddingRight =
                                          (data['paddingRight'] as num?)
                                              ?.toDouble() ??
                                          paddingRight;
                                      paddingTop =
                                          (data['paddingTop'] as num?)
                                              ?.toDouble() ??
                                          paddingTop;
                                      paddingBottom =
                                          (data['paddingBottom'] as num?)
                                              ?.toDouble() ??
                                          paddingBottom;
                                      containerWidth =
                                          (data['containerWidth'] as num?)
                                              ?.toDouble() ??
                                          containerWidth;
                                      containerHeight =
                                          (data['containerHeight'] as num?)
                                              ?.toDouble() ??
                                          containerHeight;

                                      // 行列（int）
                                      row =
                                          (data['row'] as num?)?.toInt() ?? row;
                                      column =
                                          (data['column'] as num?)?.toInt() ??
                                          column;

                                      // 同步到输入框
                                      _titleController.text = title;
                                      _subtitleController.text = subtitle;
                                      _tabulatorController.text = tabulator;
                                      _formfillerController.text = formfiller;
                                      _rowController.text = row.toString();
                                      _columnController.text = column
                                          .toString();
                                      _containerWidthController.text =
                                          containerWidth.toString();
                                      _containerHeightController.text =
                                          containerHeight.toString();
                                      _paddingLeftController.text = paddingLeft
                                          .toString();
                                      _paddingRightController.text =
                                          paddingRight.toString();
                                      _paddingTopController.text = paddingTop
                                          .toString();
                                      _paddingBottomController.text =
                                          paddingBottom.toString();
                                    });

                                    if (!mounted) return;
                                    await _update();
                                  } catch (e, s) {
                                    log('$e\n$s');
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('错误，可能文件格式不正确'),
                                      ),
                                    );
                                  }
                                },
                                icon: const Icon(
                                  Icons.file_open_rounded,
                                  size: 18,
                                ),
                                label: const Text('导入配置'),
                                style: _configOutlinedButtonStyle(context),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  bool result = await showDialog(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      title: Text('是否包含图片'),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.of(context).pop(false),
                                          child: Text('否'),
                                        ),
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.of(context).pop(true),
                                          child: Text('是'),
                                        ),
                                      ],
                                    ),
                                  );
                                  Map<String, dynamic> data = {
                                    "title": title,
                                    "titlesFontSize": titlesFontSize,
                                    "titleColor": titleColorList[0],
                                    "formfiller": formfiller,
                                    "formfillerColor": titleColorList[1],
                                    "tabulator": tabulator,
                                    "tabulatorColor": titleColorList[2],
                                    "subtitle": subtitle,
                                    "subtitleColor": titleColorList[3],
                                    "tablecontent": tablecontent,
                                    "tablecontentColors": tablecontentColors,
                                    "tablecontentBackground":
                                        tablecontentBackground,
                                    "tablecontentFontSize":
                                        tablecontentFontSize,
                                    "tablecontentImages": result
                                        ? tablecontentImages
                                        : null,
                                    "tablecontentImagesSize":
                                        tablecontentImagesSize,
                                    "tablecontentImagesContainerColor":
                                        tablecontentImagesContainerColor,
                                    "paddingLeft": paddingLeft,
                                    "paddingRight": paddingRight,
                                    "paddingTop": paddingTop,
                                    "paddingBottom": paddingBottom,

                                    "containerWidth": containerWidth,
                                    "containerHeight": containerHeight,

                                    "row": row,
                                    "column": column,
                                  };
                                  await FilePicker.saveFile(
                                    dialogTitle: '保存配置',
                                    fileName: 'chartShareConfig.json',
                                    type: FileType.custom,
                                    allowedExtensions: ['json'],
                                    bytes: Utf8Encoder().convert(
                                      jsonEncode(data),
                                    ),
                                  );
                                },
                                icon: const Icon(
                                  Icons.save_alt_rounded,
                                  size: 18,
                                ),
                                label: const Text('导出配置'),
                                style: _configOutlinedButtonStyle(context),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _buildConfigSectionHeader(BuildContext context) {
  final ColorScheme cs = Theme.of(context).colorScheme;
  return Row(
    children: [
      Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: cs.primary.withAlpha(30),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Icon(Icons.tune_rounded, size: 20, color: cs.primary),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '设置',
              style: TextStyle(
                fontSize: 19,
                height: 1.2,
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '调整后预览会立即刷新',
              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    ],
  );
}

ButtonStyle _configOutlinedButtonStyle(BuildContext context) {
  final ColorScheme cs = Theme.of(context).colorScheme;
  return OutlinedButton.styleFrom(
    minimumSize: const Size.fromHeight(44),
    foregroundColor: cs.primary,
    textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
    padding: const EdgeInsets.symmetric(horizontal: 12),
    side: BorderSide(color: cs.outlineVariant.withAlpha(90), width: 0.9),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  );
}

ButtonStyle _configFilledButtonStyle(BuildContext context) {
  final ColorScheme cs = Theme.of(context).colorScheme;
  return FilledButton.styleFrom(
    minimumSize: const Size.fromHeight(48),
    backgroundColor: cs.primary,
    foregroundColor: cs.onPrimary,
    textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
  );
}

Widget _buildConfigCard(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String subtitle,
  required List<Widget> children,
}) {
  final ColorScheme cs = Theme.of(context).colorScheme;
  return Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
    decoration: BoxDecoration(
      color: cs.surfaceContainerHigh.withAlpha(150),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: cs.outlineVariant.withAlpha(45), width: 0.8),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withAlpha(18),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: cs.primary.withAlpha(28),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 18, color: cs.primary),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    ),
  );
}

Widget _buildConfigField(
  BuildContext context, {
  required String label,
  required TextEditingController controller,
  required ValueChanged<String> onChanged,
  Widget? trailing,
}) {
  final ColorScheme cs = Theme.of(context).colorScheme;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: cs.onSurfaceVariant,
        ),
      ),
      const SizedBox(height: 6),
      Row(
        children: [
          Expanded(
            child: TextFormField(
              controller: controller,
              onChanged: onChanged,
              style: TextStyle(fontSize: 14, color: cs.onSurface),
              decoration: InputDecoration(
                filled: true,
                fillColor: cs.surface.withAlpha(170),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 12,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: cs.outlineVariant.withAlpha(70),
                    width: 0.8,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: cs.primary.withAlpha(120),
                    width: 1.2,
                  ),
                ),
              ),
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 10), trailing],
        ],
      ),
    ],
  );
}

Widget _buildTitleColorPicker(
  BuildContext context,
  Function update,
  List titleColorList,
  int index,
) {
  final ColorScheme cs = Theme.of(context).colorScheme;
  return Container(
    padding: const EdgeInsets.all(2),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: cs.outlineVariant.withAlpha(90), width: 0.9),
      color: cs.surface.withAlpha(170),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: () async {
          int colorint = Colors.black.toARGB32();
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              scrollable: true,
              title: Text('选择颜色'),
              content: ColorPicker(
                pickerColor: Color(colorint),
                onColorChanged: (value) => colorint = value.toARGB32(),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    return;
                  },
                  child: Text('取消'),
                ),
                TextButton(
                  onPressed: () {
                    // tablecontent[i] = 'test';
                    Navigator.of(context).pop();
                    titleColorList[index] = colorint;
                    update();
                  },
                  child: Text('确定'),
                ),
              ],
            ),
          );
        },
        child: Container(
          decoration: BoxDecoration(
            gradient: SweepGradient(
              colors: [
                Colors.red,
                Colors.orange,
                Colors.yellow,
                Colors.green,
                Colors.cyan,
                Colors.blue,
                Colors.purple,
                Colors.pink,
              ],
            ),
          ),
          height: 40,
          width: 40,
        ),
      ),
    ),
  );
}

Widget _buildSelectWidget(
  BuildContext context,
  String type,
  List targetList, // 要批量修改的列表
  Function update,
) {
  final ColorScheme cs = Theme.of(context).colorScheme;
  return ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    leading: Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: cs.primary.withAlpha(28),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(Icons.format_size_rounded, size: 18, color: cs.primary),
    ),
    title: Text(
      type,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: cs.onSurface,
      ),
    ),
    trailing: Icon(
      Icons.chevron_right_rounded,
      size: 20,
      color: cs.onSurfaceVariant,
    ),
    onTap: () async {
      double value = 18;
      await showDialog(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text('设置$type'),
          content: TextFormField(
            initialValue: '18',
            onChanged: (v) {
              if (double.tryParse(v) != null) {
                value = double.parse(v);
              }
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () {
                for (int i = 0; i < targetList.length; i++) {
                  targetList[i] = value;
                }
                Navigator.pop(context);
                Navigator.pop(context);
                update();
              },
              child: const Text('确定'),
            ),
          ],
        ),
      );
    },
  );
}

Widget _buildColorSelectWidget(
  BuildContext context,
  String type,
  List targetList,
  Function update,
) {
  final ColorScheme cs = Theme.of(context).colorScheme;
  return ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    leading: Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: cs.primary.withAlpha(28),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(Icons.palette_rounded, size: 18, color: cs.primary),
    ),
    title: Text(
      type,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: cs.onSurface,
      ),
    ),
    trailing: Icon(
      Icons.chevron_right_rounded,
      size: 20,
      color: cs.onSurfaceVariant,
    ),
    onTap: () async {
      int color = Colors.black.toARGB32();
      await showDialog(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text('设置$type'),
          content: ColorPicker(
            pickerColor: Color(color),
            onColorChanged: (v) => color = v.toARGB32(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () {
                for (int i = 0; i < targetList.length; i++) {
                  targetList[i] = color;
                }
                Navigator.pop(context);
                Navigator.pop(context);
                update();
              },
              child: const Text('确定'),
            ),
          ],
        ),
      );
    },
  );
}

Widget _buildTitleFontSizeInputWidget(
  BuildContext context,
  Function update,
  List targetList,
  int index,
) {
  return IconButton(
    onPressed: () {
      double fontSize = targetList[index];
      double? fontSizeTemp;
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('设置字体大小'),
          content: Row(
            children: [
              Expanded(
                child: TextFormField(
                  initialValue: fontSize.toString(),
                  onChanged: (value) => fontSizeTemp = double.tryParse(value),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: Text('取消'),
            ),
            TextButton(
              onPressed: () {
                if (fontSizeTemp != null) {
                  targetList[index] = fontSizeTemp;
                }
                update();
                Navigator.pop(context);
              },
              child: Text('确定'),
            ),
          ],
        ),
      );
    },
    icon: Icon(Icons.font_download_outlined),
  );
}
