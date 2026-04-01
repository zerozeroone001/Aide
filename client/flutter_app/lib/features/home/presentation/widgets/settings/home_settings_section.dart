part of '../../../home_page.dart';

extension _HomeSettingsSection on _HomePageState {
  Future<void> _pickSettingsAvatar() async {
    final Uint8List? bytes = await _pickSingleImage();
    if (!mounted || bytes == null) return;
    setState(() {
      _settingsAvatarBytes = bytes;
    });
  }

  Future<void> _saveSettings(HomeThemeStyle theme) async {
    final FormState? form = _settingsFormKey.currentState;
    if (form == null || !form.validate()) return;

    final String newPassword = _newPasswordController.text.trim();
    final String confirmPassword = _confirmPasswordController.text.trim();
    if (newPassword.isNotEmpty && newPassword != confirmPassword) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('两次输入的新密码不一致，请重新确认')),
      );
      return;
    }

    setState(() {
      _savingSettings = true;
    });
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    setState(() {
      _savingSettings = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('设置已保存')),
    );
  }

  Future<void> _refreshDataHomeFiles({bool force = false}) async {
    if (_loadingDataHomeFiles) return;
    if (!force &&
        _dataHomeFileEntries.isNotEmpty &&
        _dataHomeFilesUpdatedAt != null &&
        DateTime.now().difference(_dataHomeFilesUpdatedAt!).inSeconds < 10) {
      return;
    }

    if (mounted) {
      setState(() {
        _loadingDataHomeFiles = true;
        _dataHomeFileError = '';
      });
    } else {
      _loadingDataHomeFiles = true;
      _dataHomeFileError = '';
    }

    try {
      final Directory root = await AppDataHome.resolveRootDirectory();
      final List<_DataHomeFileEntry> next = <_DataHomeFileEntry>[];
      bool truncated = false;
      int seen = 0;
      const int maxItems = 3000;
      final String prefix = root.path.endsWith(Platform.pathSeparator)
          ? root.path
          : '${root.path}${Platform.pathSeparator}';

      await for (final FileSystemEntity entity
          in root.list(recursive: true, followLinks: false)) {
        if (seen >= maxItems) {
          truncated = true;
          break;
        }
        seen++;
        final bool isDirectory = entity is Directory;
        final FileStat stat = await entity.stat();
        String relative = entity.path;
        if (relative.startsWith(prefix)) {
          relative = relative.substring(prefix.length);
        } else if (relative.startsWith(root.path)) {
          relative = relative.substring(root.path.length);
        }
        while (relative.startsWith(Platform.pathSeparator)) {
          relative = relative.substring(1);
        }
        if (relative.trim().isEmpty) {
          continue;
        }
        relative = relative.replaceAll('\\', '/');
        final int depth = '/'.allMatches(relative).length;
        next.add(
          _DataHomeFileEntry(
            relativePath: relative,
            isDirectory: isDirectory,
            sizeBytes: isDirectory ? 0 : stat.size,
            modifiedAt: stat.modified,
            depth: depth,
          ),
        );
      }

      next.sort((a, b) {
        if (a.isDirectory != b.isDirectory) {
          return a.isDirectory ? -1 : 1;
        }
        return a.relativePath.compareTo(b.relativePath);
      });

      if (!mounted) return;
      setState(() {
        _dataHomeRootPath = root.path;
        _dataHomeFileEntries
          ..clear()
          ..addAll(next);
        _dataHomeFileTruncated = truncated;
        _dataHomeFilesUpdatedAt = DateTime.now();
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _dataHomeFileError = '加载 AIDE_HOME 文件失败: $error';
      });
    } finally {
      if (mounted) {
        setState(() {
          _loadingDataHomeFiles = false;
        });
      } else {
        _loadingDataHomeFiles = false;
      }
    }
  }

  Widget _buildSettingsPage(HomeThemeStyle theme) {
    if (_settingsTabIndex == 1 &&
        _dataHomeFileEntries.isEmpty &&
        !_loadingDataHomeFiles &&
        _dataHomeFileError.isEmpty) {
      unawaited(_refreshDataHomeFiles(force: true));
    }

    return DefaultTabController(
      length: 2,
      initialIndex: _settingsTabIndex.clamp(0, 1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '系统配置',
            style: TextStyle(
              color: theme.textMain,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '管理账号、AI 配置与本地文件（AIDE_HOME）。',
            style: TextStyle(color: theme.textSub),
          ),
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              color: theme.popupBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.panelEdge),
            ),
            child: TabBar(
              onTap: (int index) {
                setState(() {
                  _settingsTabIndex = index;
                });
                if (index == 1) {
                  unawaited(_refreshDataHomeFiles(force: true));
                }
              },
              indicatorColor: theme.accentColor,
              labelColor: theme.textMain,
              unselectedLabelColor: theme.textSub,
              tabs: const <Tab>[
                Tab(text: '配置'),
                Tab(text: '文件'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: TabBarView(
              children: <Widget>[
                _buildSettingsConfigTab(theme),
                _buildSettingsFilesTab(theme),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsConfigTab(HomeThemeStyle theme) {
    return SingleChildScrollView(
      child: Form(
        key: _settingsFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _buildAiProviderSettingsCard(theme),
            const SizedBox(height: 12),
            _buildSettingsProfileCard(theme),
            const SizedBox(height: 12),
            _buildSettingsSecurityCard(theme),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                ElevatedButton.icon(
                  onPressed: _savingSettings
                      ? null
                      : () {
                          _saveSettings(theme);
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.accentColor,
                    foregroundColor: theme.frameColor.computeLuminance() > 0.5
                        ? const Color(0xFF111318)
                        : Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  icon: _savingSettings
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined, size: 16),
                  label: Text(_savingSettings ? '保存中...' : '保存账号配置'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsProfileCard(HomeThemeStyle theme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.popupBg,
        border: Border.all(color: theme.panelEdge),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              CircleAvatar(
                radius: 34,
                backgroundColor: theme.avatarBg,
                backgroundImage: _settingsAvatarBytes == null
                    ? null
                    : MemoryImage(_settingsAvatarBytes!),
                child: _settingsAvatarBytes == null
                    ? const Text(
                        'O',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '头像设置',
                      style: TextStyle(
                        color: theme.textMain,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '支持 JPG/PNG，建议 1:1 比例，单文件不超过 2MB。',
                      style: TextStyle(color: theme.textSub, fontSize: 12),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: _pickSettingsAvatar,
                style: OutlinedButton.styleFrom(
                  foregroundColor: theme.textMain,
                  side: BorderSide(color: theme.panelEdge),
                ),
                icon: const Icon(Icons.upload_rounded, size: 16),
                label: const Text('上传头像'),
              ),
              const SizedBox(width: 8),
              if (_settingsAvatarBytes != null)
                TextButton(
                  onPressed: () {
                    setState(() {
                      _settingsAvatarBytes = null;
                    });
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFD1767E),
                  ),
                  child: const Text('移除'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _nicknameController,
            style: TextStyle(color: theme.textMain),
            decoration: _settingsInputDecoration(
              theme,
              label: '昵称',
              hint: '请输入你的显示名称',
              prefixIcon: Icons.badge_outlined,
            ),
            validator: (String? value) {
              if (value == null || value.trim().isEmpty) {
                return '昵称不能为空';
              }
              if (value.trim().length > 32) {
                return '昵称长度不能超过 32 个字符';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            style: TextStyle(color: theme.textMain),
            decoration: _settingsInputDecoration(
              theme,
              label: '邮箱',
              hint: '请输入可用邮箱地址',
              prefixIcon: Icons.mail_outline_rounded,
            ),
            validator: (String? value) {
              final String text = (value ?? '').trim();
              if (text.isEmpty) {
                return '邮箱不能为空';
              }
              const String emailPattern =
                  r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$';
              if (!RegExp(emailPattern).hasMatch(text)) {
                return '邮箱格式不正确';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsSecurityCard(HomeThemeStyle theme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.popupBg,
        border: Border.all(color: theme.panelEdge),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '密码安全',
            style: TextStyle(
              color: theme.textMain,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _currentPasswordController,
            obscureText: !_showCurrentPassword,
            style: TextStyle(color: theme.textMain),
            decoration: _settingsInputDecoration(
              theme,
              label: '当前密码',
              hint: '如需修改密码，请先输入当前密码',
              prefixIcon: Icons.lock_outline_rounded,
              suffixIcon: IconButton(
                onPressed: () {
                  setState(() {
                    _showCurrentPassword = !_showCurrentPassword;
                  });
                },
                icon: Icon(
                  _showCurrentPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: theme.textSub,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _newPasswordController,
            obscureText: !_showNewPassword,
            style: TextStyle(color: theme.textMain),
            decoration: _settingsInputDecoration(
              theme,
              label: '新密码',
              hint: '至少 8 位字符',
              prefixIcon: Icons.enhanced_encryption_outlined,
              suffixIcon: IconButton(
                onPressed: () {
                  setState(() {
                    _showNewPassword = !_showNewPassword;
                  });
                },
                icon: Icon(
                  _showNewPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: theme.textSub,
                ),
              ),
            ),
            validator: (String? value) {
              final String text = (value ?? '').trim();
              if (text.isNotEmpty && text.length < 8) {
                return '新密码长度至少 8 位';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _confirmPasswordController,
            obscureText: !_showConfirmPassword,
            style: TextStyle(color: theme.textMain),
            decoration: _settingsInputDecoration(
              theme,
              label: '确认新密码',
              hint: '请再次输入新密码',
              prefixIcon: Icons.password_rounded,
              suffixIcon: IconButton(
                onPressed: () {
                  setState(() {
                    _showConfirmPassword = !_showConfirmPassword;
                  });
                },
                icon: Icon(
                  _showConfirmPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: theme.textSub,
                ),
              ),
            ),
            validator: (String? value) {
              final String text = (value ?? '').trim();
              if (text.isNotEmpty &&
                  text != _newPasswordController.text.trim()) {
                return '两次输入的密码不一致';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsFilesTab(HomeThemeStyle theme) {
    final List<_DataHomeFileEntry> entries = _dataHomeFileEntries;
    final int fileCount = entries.where((item) => !item.isDirectory).length;
    final int dirCount = entries.where((item) => item.isDirectory).length;
    final int totalBytes = entries.fold<int>(
      0,
      (int sum, _DataHomeFileEntry item) => sum + item.sizeBytes,
    );
    final String updatedAt = _dataHomeFilesUpdatedAt == null
        ? '--'
        : _formatRecordDate(_dataHomeFilesUpdatedAt!);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.popupBg,
        border: Border.all(color: theme.panelEdge),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                'AIDE_HOME 文件',
                style: TextStyle(
                  color: theme.textMain,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: _loadingDataHomeFiles
                    ? null
                    : () {
                        _refreshDataHomeFiles(force: true);
                      },
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: theme.panelEdge),
                  foregroundColor: theme.textMain,
                ),
                icon: _loadingDataHomeFiles
                    ? SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.8,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(theme.accentColor),
                        ),
                      )
                    : const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('刷新'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SelectableText(
            _dataHomeRootPath.trim().isEmpty
                ? 'AIDE_HOME: --'
                : _dataHomeRootPath,
            style: TextStyle(color: theme.textSub, fontSize: 12),
          ),
          const SizedBox(height: 6),
          Text(
            '文件 $fileCount | 目录 $dirCount | 占用 ${_formatSize(totalBytes)} | 更新 $updatedAt',
            style: TextStyle(color: theme.textSub, fontSize: 12),
          ),
          if (_dataHomeFileTruncated) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              '当前仅展示前 3000 项，已截断。',
              style: const TextStyle(color: Color(0xFFE39D65), fontSize: 12),
            ),
          ],
          if (_dataHomeFileError.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              _dataHomeFileError,
              style: const TextStyle(color: Color(0xFFE27783), fontSize: 12),
            ),
          ],
          const SizedBox(height: 10),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: theme.panelColor,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: theme.panelEdge),
              ),
              child: entries.isEmpty
                  ? Center(
                      child: Text(
                        _loadingDataHomeFiles ? '加载中...' : '暂无文件',
                        style: TextStyle(color: theme.textSub, fontSize: 13),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(8),
                      itemCount: entries.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 6),
                      itemBuilder: (BuildContext context, int index) {
                        final _DataHomeFileEntry item = entries[index];
                        return _buildDataHomeFileItem(theme, item);
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDataHomeFileItem(
    HomeThemeStyle theme,
    _DataHomeFileEntry entry,
  ) {
    final String modified = _formatSettingsDateTime(entry.modifiedAt);
    final String sizeText =
        entry.isDirectory ? '目录' : _formatSize(entry.sizeBytes);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: theme.popupBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.panelEdge),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            entry.isDirectory
                ? Icons.folder_open_rounded
                : Icons.insert_drive_file_outlined,
            size: 16,
            color: entry.isDirectory ? const Color(0xFFE3B66F) : theme.textSub,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${'  ' * entry.depth}${entry.relativePath}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: theme.textMain,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            sizeText,
            style: TextStyle(color: theme.textSub, fontSize: 11),
          ),
          const SizedBox(width: 8),
          Text(
            modified,
            style: TextStyle(color: theme.textSub, fontSize: 11),
          ),
        ],
      ),
    );
  }

  InputDecoration _settingsInputDecoration(
    HomeThemeStyle theme, {
    required String label,
    required String hint,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: TextStyle(color: theme.textSub),
      hintStyle: TextStyle(color: theme.textSub.withValues(alpha: 0.75)),
      prefixIcon: Icon(prefixIcon, size: 18, color: theme.textSub),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: theme.panelColor,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: theme.panelEdge),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: theme.panelEdge),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: theme.accentColor),
      ),
    );
  }

  String _formatSize(int bytes) {
    if (bytes <= 0) return '0 B';
    const List<String> units = <String>['B', 'KB', 'MB', 'GB', 'TB'];
    double value = bytes.toDouble();
    int index = 0;
    while (value >= 1024 && index < units.length - 1) {
      value /= 1024;
      index++;
    }
    return '${value >= 100 || index == 0 ? value.toStringAsFixed(0) : value.toStringAsFixed(2)} ${units[index]}';
  }

  String _formatSettingsDateTime(DateTime dateTime) {
    final String y = dateTime.year.toString().padLeft(4, '0');
    final String m = dateTime.month.toString().padLeft(2, '0');
    final String d = dateTime.day.toString().padLeft(2, '0');
    final String h = dateTime.hour.toString().padLeft(2, '0');
    final String mm = dateTime.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $h:$mm';
  }
}
