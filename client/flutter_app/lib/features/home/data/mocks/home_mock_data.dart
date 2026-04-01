part of '../../home_page.dart';

const Map<String, List<String>> _providerModels = <String, List<String>>{
  'OpenAI': <String>['gpt-5.4', 'gpt-5.4-mini', 'o4-mini'],
  'Claude': <String>['claude-3.7-sonnet', 'claude-3.5-haiku'],
  'Gemini': <String>['gemini-3.1-pro', 'gemini-3.1-flash'],
  'Grok': <String>['grok-4.1-thinking', 'grok-imagine-1.0'],
  'DeepSeek': <String>['deepseek-v3', 'deepseek-r1'],
  'Qwen': <String>['qwen-max', 'qwen-plus'],
};

const List<_ModelVendor> _modelVendors = <_ModelVendor>[
  _ModelVendor(
    rank: 1,
    logoText: 'OA',
    name: 'OpenAI',
    status: _ModelAccessStatus.connected,
  ),
  _ModelVendor(
    rank: 2,
    logoText: 'DS',
    name: 'DeepSeek',
    status: _ModelAccessStatus.connected,
  ),
  _ModelVendor(
    rank: 3,
    logoText: 'AN',
    name: 'Anthropic',
    status: _ModelAccessStatus.connected,
  ),
  _ModelVendor(
    rank: 4,
    logoText: 'GG',
    name: 'Google Gemini',
    status: _ModelAccessStatus.connected,
  ),
  _ModelVendor(
    rank: 5,
    logoText: 'QW',
    name: 'Qwen (\u901a\u4e49\u5343\u95ee)',
    status: _ModelAccessStatus.connected,
  ),
  _ModelVendor(
    rank: 6,
    logoText: 'ZS',
    name: 'Zhipu GLM',
    status: _ModelAccessStatus.connected,
  ),
  _ModelVendor(
    rank: 7,
    logoText: 'M1',
    name: 'MiniMax',
    status: _ModelAccessStatus.connected,
  ),
  _ModelVendor(
    rank: 8,
    logoText: 'BY',
    name: 'Doubao (\u8c46\u5305)',
    status: _ModelAccessStatus.planned,
  ),
  _ModelVendor(
    rank: 9,
    logoText: 'ER',
    name: 'ERNIE (\u6587\u5fc3\u4e00\u8a00)',
    status: _ModelAccessStatus.planned,
  ),
  _ModelVendor(
    rank: 10,
    logoText: 'ME',
    name: 'Meta Llama',
    status: _ModelAccessStatus.planned,
  ),
  _ModelVendor(
    rank: 11,
    logoText: 'MS',
    name: 'Mistral',
    status: _ModelAccessStatus.planned,
  ),
  _ModelVendor(
    rank: 12,
    logoText: 'X',
    name: 'xAI Grok',
    status: _ModelAccessStatus.disconnected,
  ),
];

const List<_MenuItem> _menus = <_MenuItem>[
  _MenuItem(icon: Icons.dashboard_rounded, title: '\u4eea\u8868\u76d8'),
  _MenuItem(icon: Icons.smart_toy_outlined, title: '\u52a9\u7406'),
  _MenuItem(icon: Icons.chat_bubble_outline_rounded, title: '\u804a\u5929'),
  _MenuItem(icon: Icons.work_outline_rounded, title: '\u6280\u80fd'),
  _MenuItem(icon: Icons.task_alt_rounded, title: '\u4efb\u52a1'),
  _MenuItem(icon: Icons.memory_rounded, title: '\u6a21\u578b'),
  _MenuItem(icon: Icons.settings_rounded, title: '\u914d\u7f6e'),
];

const List<_ShareItem> _providerShares = <_ShareItem>[
  _ShareItem('OpenAI', 6800),
  _ShareItem('Claude', 2400),
  _ShareItem('Gemini', 1900),
  _ShareItem('Grok', 1600),
  _ShareItem('DeepSeek', 1200),
  _ShareItem('Qwen', 900),
];

const List<_ShareItem> _modelShares = <_ShareItem>[
  _ShareItem('gpt-5.4', 3600),
  _ShareItem('grok-4.1-thinking', 1700),
  _ShareItem('grok-imagine-1.0', 900),
  _ShareItem('gemini-3.1-pro', 1900),
  _ShareItem('claude-3.7-sonnet', 2200),
  _ShareItem('deepseek-v3', 1000),
  _ShareItem('qwen-max', 700),
];

const List<_ModelMonitorItem> _modelMonitors = <_ModelMonitorItem>[
  _ModelMonitorItem(
    provider: 'OpenAI',
    model: 'gpt-5.4',
    status: _ModelMonitorStatus.normal,
    latencyMs: 732,
  ),
  _ModelMonitorItem(
    provider: 'OpenAI',
    model: 'gpt-5.4-mini',
    status: _ModelMonitorStatus.normal,
    latencyMs: 486,
  ),
  _ModelMonitorItem(
    provider: 'Anthropic',
    model: 'claude-3.7-sonnet',
    status: _ModelMonitorStatus.normal,
    latencyMs: 921,
  ),
  _ModelMonitorItem(
    provider: 'Google',
    model: 'gemini-3.1-pro',
    status: _ModelMonitorStatus.warning,
    latencyMs: 1328,
  ),
  _ModelMonitorItem(
    provider: 'xAI',
    model: 'grok-4.1-thinking',
    status: _ModelMonitorStatus.normal,
    latencyMs: 894,
  ),
  _ModelMonitorItem(
    provider: 'DeepSeek',
    model: 'deepseek-v3',
    status: _ModelMonitorStatus.normal,
    latencyMs: 798,
  ),
  _ModelMonitorItem(
    provider: 'Qwen',
    model: 'qwen-max',
    status: _ModelMonitorStatus.warning,
    latencyMs: 1186,
  ),
];

const List<String> _alerts = <String>[
  '\u4e2d\u6587\u6587\u6848\u5df2\u4fee\u590d',
  '\u4e2d\u6587\u6587\u6848\u5df2\u4fee\u590d',
];
const List<_TaskItem> _mockTasks = <_TaskItem>[
  _TaskItem(
    id: 'task_001',
    name: '\u4e2d\u6587\u6587\u6848\u5df2\u4fee\u590d',
    vendor: 'OpenAI',
    model: 'gpt-5.4',
    checklist: '\u4e2d\u6587\u6587\u6848\u5df2\u4fee\u590d',
    description: '\u4e2d\u6587\u6587\u6848\u5df2\u4fee\u590d',
    runAt: '2026-03-26 18:00',
    status: 'running',
    colorValue: 0xFF1F4C63,
  ),
  _TaskItem(
    id: 'task_002',
    name: '\u4e2d\u6587\u6587\u6848\u5df2\u4fee\u590d',
    vendor: 'Claude',
    model: 'claude-3.7-sonnet',
    checklist: '\u4e2d\u6587\u6587\u6848\u5df2\u4fee\u590d',
    description: '\u4e2d\u6587\u6587\u6848\u5df2\u4fee\u590d',
    runAt: '2026-03-26 21:30',
    status: 'pending',
    colorValue: 0xFF3F4F21,
  ),
  _TaskItem(
    id: 'task_003',
    name: '\u4e2d\u6587\u6587\u6848\u5df2\u4fee\u590d',
    vendor: 'Gemini',
    model: 'gemini-3.1-pro',
    checklist: '\u4e2d\u6587\u6587\u6848\u5df2\u4fee\u590d',
    description: '\u4e2d\u6587\u6587\u6848\u5df2\u4fee\u590d',
    runAt: '2026-03-24 09:00',
    status: 'success',
    colorValue: 0xFF4E2F6D,
  ),
];
const _MockChatResponse _mockChatData = _MockChatResponse(
  id: 'resp_mock_20260325_001',
  object: 'chat.session.list',
  createdAt: '2026-03-25T10:32:00+08:00',
  sessions: <_MockSession>[
    _MockSession(
      id: 'sess_product_review',
      title: '\u9700\u6c42\u8bc4\u5ba1\u8bb0\u5f55',
      orchestratorAgentId: 'agent_planner',
      agents: <_SessionAgent>[
        _SessionAgent(
          id: 'agent_planner',
          name: '\u9700\u6c42\u89c4\u5212 Agent',
          role: 'planner',
          model: 'gpt-5.4',
          avatar: 'P',
        ),
        _SessionAgent(
          id: 'agent_fe',
          name: '\u524d\u7aef\u5b9e\u73b0 Agent',
          role: 'frontend',
          model: 'gpt-5.4-mini',
          avatar: 'F',
        ),
        _SessionAgent(
          id: 'agent_qa',
          name: '\u6d4b\u8bd5\u9a8c\u8bc1 Agent',
          role: 'qa',
          model: 'gpt-5.4-mini',
          avatar: 'Q',
        ),
      ],
      messages: <_SessionMessage>[
        _SessionMessage(
          id: 'msg_001',
          role: 'user',
          agentId: 'user',
          content:
              '\u5e2e\u6211\u6574\u7406\u672c\u5468\u8fed\u4ee3\u76ee\u6807\uff0c\u91cd\u70b9\u5728\u804a\u5929\u9875\u9762\u4f53\u9a8c\u4f18\u5316\u3002',
          time: '10:31',
          tokenUsage: 128,
        ),
        _SessionMessage(
          id: 'msg_002',
          role: 'assistant',
          agentId: 'agent_planner',
          content:
              '\u6536\u5230\u3002\u6211\u5148\u8f93\u51fa\u5206\u5de5\u65b9\u6848\uff0c\u518d\u5b89\u6392\u524d\u7aef\u548c\u6d4b\u8bd5\u5e76\u884c\u63a8\u8fdb\u3002',
          time: '10:31',
          tokenUsage: 236,
        ),
        _SessionMessage(
          id: 'msg_003',
          role: 'assistant',
          agentId: 'agent_fe',
          content:
              '\u5df2\u5b8c\u6210\u8f93\u5165\u6846\u6837\u5f0f\u548c\u4f1a\u8bdd\u5207\u6362\u6539\u9020\uff0c\u5f85\u4f60\u786e\u8ba4\u89c6\u89c9\u7ec6\u8282\u3002',
          time: '10:32',
          tokenUsage: 192,
        ),
      ],
      thoughtSteps: <_ThoughtStep>[
        _ThoughtStep(
          id: 'step_001',
          agentId: 'agent_planner',
          title: '\u9700\u6c42\u62c6\u89e3',
          detail:
              '\u5c06\u4efb\u52a1\u62c6\u4e3a\u5e03\u5c40\u8c03\u6574\u3001\u4ea4\u4e92\u4f18\u5316\u3001\u6570\u636e\u7ed3\u6784\u5347\u7ea7\u4e09\u90e8\u5206\u3002',
          status: 'completed',
          duration: '42ms',
        ),
        _ThoughtStep(
          id: 'step_002',
          agentId: 'agent_fe',
          title: '\u9875\u9762\u6539\u9020',
          detail:
              '\u5b8c\u6210\u804a\u5929\u533a\u5e03\u5c40\u4e0e\u8f93\u5165\u6846\u6837\u5f0f\u91cd\u6784\u3002',
          status: 'completed',
          duration: '86ms',
        ),
        _ThoughtStep(
          id: 'step_003',
          agentId: 'agent_qa',
          title: '\u56de\u5f52\u68c0\u67e5',
          detail:
              '\u6b63\u5728\u6838\u5bf9\u7a84\u5c4f\u5e03\u5c40\u4e0e\u8fb9\u754c\u72b6\u6001\u3002',
          status: 'running',
          duration: '131ms',
        ),
      ],
    ),
    _MockSession(
      id: 'sess_release_check',
      title: '\u53d1\u5e03\u524d\u68c0\u67e5\u6e05\u5355',
      orchestratorAgentId: 'agent_release',
      agents: <_SessionAgent>[
        _SessionAgent(
          id: 'agent_release',
          name: '\u53d1\u5e03\u534f\u8c03 Agent',
          role: 'release',
          model: 'gpt-5.4',
          avatar: 'R',
        ),
        _SessionAgent(
          id: 'agent_ops',
          name: '\u8fd0\u7ef4 Agent',
          role: 'ops',
          model: 'gpt-5.4-mini',
          avatar: 'O',
        ),
      ],
      messages: <_SessionMessage>[
        _SessionMessage(
          id: 'msg_101',
          role: 'user',
          agentId: 'user',
          content:
              '\u53d1\u5e03\u524d\u8fd8\u7f3a\u54ea\u4e9b\u68c0\u67e5\u9879\uff1f',
          time: '11:05',
          tokenUsage: 102,
        ),
        _SessionMessage(
          id: 'msg_102',
          role: 'assistant',
          agentId: 'agent_release',
          content:
              '\u5efa\u8bae\u5148\u8fc7\u63a5\u53e3\u56de\u5f52\u3001\u9759\u6001\u8d44\u6e90\u6821\u9a8c\u3001\u544a\u8b66\u9608\u503c\u786e\u8ba4\u3002',
          time: '11:05',
          tokenUsage: 214,
        ),
        _SessionMessage(
          id: 'msg_103',
          role: 'assistant',
          agentId: 'agent_ops',
          content:
              '\u76d1\u63a7\u6a21\u677f\u5df2\u9884\u7f6e\uff0c\u53d1\u5e03\u540e 10 \u5206\u949f\u5185\u4f1a\u91cd\u70b9\u8ddf\u8e2a\u9519\u8bef\u7387\u3002',
          time: '11:06',
          tokenUsage: 186,
        ),
      ],
      thoughtSteps: <_ThoughtStep>[
        _ThoughtStep(
          id: 'step_101',
          agentId: 'agent_release',
          title: '\u53d1\u5e03\u51c6\u5907',
          detail:
              '\u6c47\u603b\u53d1\u5e03\u7a97\u53e3\u4e0e\u98ce\u9669\u9879\u3002',
          status: 'completed',
          duration: '35ms',
        ),
        _ThoughtStep(
          id: 'step_102',
          agentId: 'agent_ops',
          title: '\u76d1\u63a7\u6821\u9a8c',
          detail:
              '\u6b63\u5728\u6821\u9a8c\u544a\u8b66\u89c4\u5219\u4e0e\u56de\u6eda\u9884\u6848\u3002',
          status: 'running',
          duration: '97ms',
        ),
      ],
    ),
    _MockSession(
      id: 'sess_api_design',
      title: 'API \u8bbe\u8ba1\u8ba8\u8bba',
      orchestratorAgentId: 'agent_api',
      agents: <_SessionAgent>[
        _SessionAgent(
          id: 'agent_api',
          name: '\u63a5\u53e3\u8bbe\u8ba1 Agent',
          role: 'api',
          model: 'gpt-5.4',
          avatar: 'A',
        ),
      ],
      messages: <_SessionMessage>[
        _SessionMessage(
          id: 'msg_201',
          role: 'user',
          agentId: 'user',
          content:
              '\u5bf9\u8bdd\u63a5\u53e3\u5efa\u8bae\u8fd4\u56de\u54ea\u4e9b\u5b57\u6bb5\uff1f',
          time: '14:12',
          tokenUsage: 96,
        ),
        _SessionMessage(
          id: 'msg_202',
          role: 'assistant',
          agentId: 'agent_api',
          content:
              '\u5efa\u8bae\u7edf\u4e00\u8fd4\u56de id\u3001role\u3001agent_id\u3001content\u3001created_at\u3001trace\u3002',
          time: '14:13',
          tokenUsage: 174,
        ),
      ],
      thoughtSteps: <_ThoughtStep>[
        _ThoughtStep(
          id: 'step_201',
          agentId: 'agent_api',
          title: '\u5b57\u6bb5\u8bbe\u8ba1',
          detail:
              '\u5df2\u4ea7\u51fa\u63a5\u53e3\u5b57\u6bb5\u8349\u6848\uff0c\u5f85\u540e\u7aef\u786e\u8ba4\u7248\u672c\u3002',
          status: 'waiting',
          duration: '--',
        ),
      ],
    ),
  ],
);

final List<_SkillItem> _mockSkills = <_SkillItem>[
  _SkillItem(
    name: 'doc',
    description: '处理与渲染 .docx 文档，适合格式化输出与结构化修改。',
    source: _SkillSource.builtIn,
    updatedAt: DateTime(2026, 3, 26, 10, 30),
    hasScripts: true,
    hasReferences: true,
    hasAssets: false,
    installedPath: '',
  ),
  _SkillItem(
    name: 'playwright',
    description: '通过浏览器自动化完成页面操作、抓取与 UI 流程验证。',
    source: _SkillSource.builtIn,
    updatedAt: DateTime(2026, 3, 25, 16, 12),
    hasScripts: true,
    hasReferences: true,
    hasAssets: false,
    installedPath: '',
  ),
];
