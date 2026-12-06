import 'dart:io';

import 'package:filesystem_picker/filesystem_picker.dart';
import 'package:flutter/material.dart';
import 'package:boatinstrument/boatinstrument_controller.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:logger/logger.dart';
import 'package:path/path.dart' as path;
import 'package:share_plus/share_plus.dart';

class LogDisplay extends StatefulWidget {
  final BoatInstrumentController _controller;

  static void show (BuildContext context, BoatInstrumentController controller) async {
    await Navigator.push(
        context, MaterialPageRoute(builder: (context) {
      return LogDisplay(controller);
    }));
  }

  const LogDisplay(this._controller, {super.key});

  @override
  State<LogDisplay> createState() => _LogDisplayState();
}

class _LogDisplayState extends State<LogDisplay> {
  Level _level = Level.info;

  @override
  Widget build(BuildContext context) {
    final lines = CircularLogOutput.getLines(_level);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Log"),
        actions: [
          if(!Platform.isLinux && !Platform.isWindows) IconButton(tooltip: 'Export Files', icon: const Icon(Icons.upload), onPressed: () {_upload(context);}),
          IconButton(tooltip: 'Share', icon: const Icon(Icons.share),
              onPressed: () {
                _share(lines);
              },
          ),
          IconButton(tooltip: (_level == Level.info)?'Show all':'Show >info', icon: Icon((_level == Level.info) ? Icons.bug_report : Icons.info),
              onPressed: () {
                setState(() {
                  _level = (_level == Level.info)?Level.all:Level.info;
                });
              }),
          IconButton(tooltip: 'Refresh', icon: const Icon(Icons.refresh),
              onPressed: () {
                setState(() {});
              }),
          IconButton(tooltip: 'Clear', icon: const Icon(Icons.delete_sweep),
              onPressed: () {
                setState(() {
                  CircularLogOutput.clearLog();
                });();
              }),
        ],
      ),
      body: ListView.builder(
        itemCount: lines.length,
        itemBuilder: (BuildContext context, int index) {
          return Text(lines[index]);
        }
      )
    );
  }

  void _share (List<String> entries) async {
    String text = entries.join('\n');

    if(Platform.isLinux || Platform.isWindows) {
      Directory dir = await documentsDirectory();
      File f = File(path.join(dir.path, '$bi.log'));
      f.writeAsStringSync(text, flush: true);
      if(mounted) widget._controller.showMessage(context, 'Log written to "${f.path}"');
    } else {
      await SharePlus.instance.share(ShareParams(text: text, subject: 'Boat Instrument Log'));
    }
  }

  void _upload (BuildContext context) async {
    Directory dir = await documentsDirectory();

    if(context.mounted) {
      String? path = await FilesystemPicker.open(
        title: 'Export',     
        context: context,
        rootDirectory: dir,
        showGoUp: false,
        fsType: FilesystemType.file,
        fileTileSelectMode: FileTileSelectMode.wholeTile);

      if(path != null) {
        await SharePlus.instance.share(ShareParams(files: [XFile(path)], subject: 'Boat Instrument Export'));
      }
    }
  }

}

class ChangeLogPage extends StatefulWidget {
  const ChangeLogPage({super.key});

  
  @override
  State<ChangeLogPage> createState() => _ChangeLogState();
}

class _ChangeLogState extends State<ChangeLogPage> {
  static Text? _log;

  @override
  void initState() {
    super.initState();
    _loadLog();
  }
  
  Future<void> _loadLog() async {
    if(_log == null) {
      String s = await rootBundle.loadString('assets/changelog');
      setState(() {
        _log = Text(s);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if(_log == null) {
      return Container();
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Change Log')),
      body: SingleChildScrollView(child: _log!));
  }
}

class _NotificationItem {
  String path;
  NotificationStatus status;

  _NotificationItem(this.path, this.status);
}

class NotificationLogDisplay extends StatefulWidget {
  final Map<String, NotificationStatus> _notifications;

  const NotificationLogDisplay(this._notifications, {super.key});

  @override
  State<NotificationLogDisplay> createState() => _NotificationLogDisplayState();
}

class _NotificationLogDisplayState extends State<NotificationLogDisplay> {
  final dateFmt = DateFormat("yyyy-MM-dd kk:mm:ss");

  @override
  Widget build(BuildContext context) {
    List<_NotificationItem> notifications = [];

    for(String path in widget._notifications.keys) {
      notifications.add(_NotificationItem(path, widget._notifications[path]!));
    }

    notifications.sort((a, b) => b.status.last.compareTo(a.status.last));

    return Scaffold(
      appBar: AppBar(
        title: const Text("Notifications"),
      ),
      body: ListView.builder(
        itemCount: notifications.length,
        itemBuilder: (BuildContext context, int index) {
          _NotificationItem ni = notifications[index];
          return ListTile(
            leading: Text(dateFmt.format(ni.status.last.toLocal())),
            title: Row(children: [
              Text(ni.status.message),
              if(ni.status.mute) Icon(Icons.volume_off)
            ]),
            subtitle: Text('${ni.status.state.name}(${ni.status.count}) ${ni.path}'));
        }
      )
    );
  }
}
