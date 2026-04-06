import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pasteboard/pasteboard.dart';

import '../../core/ai/models/ai_provider_config.dart';
import '../../core/ai/models/ai_provider_type.dart';
import '../../core/ai/models/ai_chat_models.dart';
import '../../core/ai/services/ai_gateway_service.dart';
import '../../core/ai/services/ai_provider_settings_store.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/app_data_home.dart';
import '../../core/storage/secure_storage.dart';
import '../../core/utils/logger.dart';
import 'tools/collaboration_flow_tool.dart';
import 'theme_styles/home_theme_registry.dart';
import 'theme_styles/home_theme_style.dart';

part 'data/mocks/home_mock_data.dart';
part 'domain/models/home_models.dart';
part 'domain/models/home_dashboard_stats.dart';
part 'presentation/widgets/dashboard/home_dashboard_section.dart';
part 'presentation/widgets/dashboard/components/home_dashboard_model_monitor_component.dart';
part 'presentation/widgets/dashboard/components/home_dashboard_pie_component.dart';
part 'presentation/widgets/dashboard/components/home_dashboard_token_trend_component.dart';

part 'presentation/widgets/chat/home_chat_section.dart';
part 'presentation/widgets/chat/home_chat_message_content.dart';
part 'presentation/widgets/chat/home_chat_execution_panel.dart';
part 'presentation/widgets/assistant/home_assistant_section.dart';
part 'presentation/widgets/assistant/home_assistant_profile_panel.dart';
part 'presentation/widgets/chat/home_chat_routing.dart';
part 'presentation/widgets/chat/home_chat_execution.dart';
part 'presentation/widgets/chat/home_chat_execution_helpers.dart';
part 'presentation/widgets/chat/home_chat_execution_runtime_helpers.dart';
part 'presentation/widgets/chat/home_agent_skill_picker.dart';
part 'presentation/widgets/chat/home_chat_skill_prompt.dart';
part 'presentation/widgets/tasks/home_operations_section.dart';
part 'presentation/widgets/model/home_model_page_section.dart';
part 'presentation/widgets/model/home_model_page_actions.dart';
part 'presentation/widgets/model/home_model_page_api_tools.dart';
part 'presentation/widgets/skills/home_skills_section.dart';
part 'presentation/widgets/skills/home_skills_actions.dart';
part 'presentation/widgets/skills/home_skills_import_dialog.dart';
part 'presentation/widgets/skills/home_skills_ai_draft.dart';
part 'presentation/widgets/settings/home_settings_section.dart';
part 'presentation/widgets/settings/home_ai_settings_section.dart';
part 'presentation/widgets/chat/home_conversation_section.dart';
part 'presentation/widgets/chat/home_conversation_editor_and_model_picker.dart';
part 'presentation/widgets/chat/home_conversation_editor_helpers.dart';
part 'presentation/widgets/home_layout_section.dart';
part 'presentation/widgets/theme_switch_dialog/home_theme_switch_dialog.dart';
part 'presentation/view_models/home_state_store.dart';
part 'presentation/view_models/assistant/home_assistant_workspace_controller.dart';
part 'presentation/view_models/skills/home_skills_repository_controller.dart';
part 'presentation/view_models/home_assistant_controller.dart';
part 'presentation/view_models/home_ai_provider_controller.dart';
part 'presentation/view_models/home_controller.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with
        _HomeStateStore,
        _HomeAiProviderController,
        _HomeAssistantWorkspaceController,
        _HomeSkillsRepositoryController,
        _HomeAssistantController,
        _HomeController {
  @override
  void initState() {
    super.initState();
    _sessionItems = List<_MockSession>.from(_mockChatData.sessions);
    _taskItems = List<_TaskItem>.from(_mockTasks);
    _modelVendorItems = List<_ModelVendor>.from(_modelVendors);
    _modelMonitorItems = List<_ModelMonitorItem>.from(_modelMonitors);
    _skillItems = List<_SkillItem>.from(_mockSkills);
    _load();
  }

  @override
  void dispose() {
    _chatInputController.dispose();
    _chatScrollController.dispose();
    _assistantInputController.dispose();
    _assistantScrollController.dispose();
    _nicknameController.dispose();
    _emailController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    _aiBaseUrlController.dispose();
    _aiModelController.dispose();
    _aiApiKeyController.dispose();
    _skillPromptController.dispose();
    _skillNameController.dispose();
    _skillDescriptionController.dispose();
    _skillWorkflowController.dispose();
    _draftFileContentController.dispose();
    _assistantNicknameController.dispose();
    _assistantIdentityController.dispose();
    _assistantAppearanceController.dispose();
    _assistantPersonalityController.dispose();
    _assistantStyleController.dispose();
    _assistantSystemPromptController.dispose();
    _assistantInputFocusNode.dispose();
    _assistantSpeakingTimer?.cancel();
    _systemMonitorTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final HomeThemeStyle theme = _currentTheme;

    return Scaffold(
      backgroundColor: theme.frameColor,
      body: SafeArea(
        child: Row(
          children: <Widget>[
            _buildSidebar(theme),
            Expanded(
              child: Column(
                children: <Widget>[
                  _buildTopBar(theme),
                  Expanded(
                    child: Container(
                      color: theme.frameColor,
                      padding: const EdgeInsets.all(20),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: theme.panelColor,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: _buildMainContent(theme),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
