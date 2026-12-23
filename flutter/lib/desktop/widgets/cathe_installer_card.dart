import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

const _catheInstallerVersion = '0.1.1';
const _catheInstallerAssets = <String>[
  'com.cathe.rentagent.plist',
  'handover-macos.sh',
  'jq-LICENSE.txt',
  'jq-macos-arm64',
  'provision-cathe.command',
  'README.md',
  'rent-agent.sh',
  'reset-macos.sh',
  'rustdesk-password-helper',
  'VENDOR-NOTICES.md',
  'VERSION',
];
const _catheExecutableAssets = <String>{
  'jq-macos-arm64',
  'provision-cathe.command',
  'provision-cathe.sh',
  'handover-macos.sh',
  'rent-agent.sh',
  'reset-macos.sh',
  'rustdesk-password-helper',
};

/// Entry point for the CATHE installer bundled with the RustDesk fork.
class CatheInstallerCard extends StatefulWidget {
  const CatheInstallerCard({super.key});

  @override
  State<CatheInstallerCard> createState() => _CatheInstallerCardState();
}

class _CatheInstallerCardState extends State<CatheInstallerCard> {
  bool _launching = false;
  String _error = '';

  Future<void> _openInstaller() async {
    if (_launching || !Platform.isMacOS) return;
    setState(() {
      _launching = true;
      _error = '';
    });
    try {
      final support = await getApplicationSupportDirectory();
      final parent =
          Directory('${support.path}/cathe-installer/$_catheInstallerVersion');
      await parent.create(recursive: true);
      final directory = await parent.createTemp('launch-');
      final assets = <String>{
        ..._catheInstallerAssets,
        'provision-cathe.sh',
      };
      for (final name in assets) {
        final data = await rootBundle.load('assets/cathe/$name');
        final bytes =
            data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
        await File('${directory.path}/$name').writeAsBytes(bytes, flush: true);
      }
      for (final name in _catheExecutableAssets) {
        final chmod = await Process.run('/bin/chmod', [
          '755',
          '${directory.path}/$name',
        ]);
        if (chmod.exitCode != 0) {
          throw StateError('could not set installer file permissions');
        }
      }
      final opened = await Process.run('/usr/bin/open', [
        '-a',
        'Terminal',
        '${directory.path}/provision-cathe.command',
      ]);
      if (opened.exitCode != 0) {
        throw StateError('could not open Terminal');
      }
      if (mounted) {
        setState(() {
          _launching = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _launching = false;
          _error = '安装器启动失败，请重试';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'CATHE 一键装机',
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text('配置租客环境与远程维护', style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _launching ? null : _openInstaller,
              icon: const Icon(Icons.build_outlined, size: 16),
              label: Text(_launching ? '正在打开终端…' : '打开一键装机'),
            ),
          ),
          if (_error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                _error,
                style: TextStyle(
                  color: theme.colorScheme.error,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
