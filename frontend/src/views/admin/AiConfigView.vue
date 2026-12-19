<!-- frontend/src/views/admin/AiConfigView.vue -->
<!-- AI 与机翻合并配置页：两个折叠面板（默认全展开），统一保存 -->
<script setup lang="ts">
import { ref, reactive, onMounted } from 'vue'
import { computed } from 'vue'
import { useI18n } from 'vue-i18n'
import { useRouter } from 'vue-router'
import { useMobileDrawerControl } from '@/composables/useMobileDrawer'
import { getTranslationConfig, putTranslationConfig, testTranslationConnection } from '@/api/usda'
import ProviderCard from '@/components/admin/ProviderCard.vue'
import { normalizeTranslationConfig } from '@/utils/translationConfig'

const router = useRouter()
const { t } = useI18n()
const { isDesktop, toggleSidebar } = useMobileDrawerControl()
const goBack = () => router.back()

const isLocalMode = computed(() => import.meta.env.VITE_STORAGE_MODE === 'local')
// claude_code 依赖服务器 PATH 中的 claude CLI，纯前端本地模式不可用，隐藏该 provider
type FieldType = 'text' | 'password' | 'switch'
interface ProviderField { key: string; label: string; type?: FieldType }
interface ProviderDef { key: string; title: string; hint?: string; fields: ProviderField[] }

// AI 翻译 provider 字段配置（Claude Code / OpenAI 兼容 / Anthropic 兼容）
const AI_PROVIDERS = computed<ProviderDef[]>(() => [
  {
    key: 'claude_code',
    title: t('adminAI.providers.claudeCode'),
    hint: t('adminAI.providers.claudeCodeHint'),
    fields: [{ key: 'enabled', label: t('adminAI.fields.enabled'), type: 'switch' }],
  },
  {
    key: 'codex',
    title: t('adminAI.providers.codex'),
    hint: t('adminAI.providers.codexHint'),
    fields: [{ key: 'enabled', label: t('adminAI.fields.enabled'), type: 'switch' }],
  },
  {
    key: 'openai',
    title: t('adminAI.providers.openaiCompatible'),
    fields: [
      { key: 'enabled', label: t('adminAI.fields.enabled'), type: 'switch' },
      { key: 'base_url', label: t('adminAI.fields.baseUrl') },
      { key: 'api_key', label: t('adminAI.fields.apiKey'), type: 'password' },
      { key: 'model', label: t('adminAI.fields.model') },
    ],
  },
  {
    key: 'anthropic',
    title: t('adminAI.providers.anthropicCompatible'),
    fields: [
      { key: 'enabled', label: t('adminAI.fields.enabled'), type: 'switch' },
      { key: 'base_url', label: t('adminAI.fields.baseUrl') },
      { key: 'api_key', label: t('adminAI.fields.apiKey'), type: 'password' },
      { key: 'model', label: t('adminAI.fields.model') },
    ],
  },
])

const aiProviders = computed(() =>
  isLocalMode.value
    ? AI_PROVIDERS.value.filter((p) => p.key !== 'claude_code' && p.key !== 'codex')
    : AI_PROVIDERS.value,
)

// 机器翻译 provider 字段配置（百度 / 阿里云 / DeepL）
const MT_PROVIDERS = computed<ProviderDef[]>(() => [
  {
    key: 'baidu',
    title: t('adminAI.providers.baidu'),
    fields: [
      { key: 'enabled', label: t('adminAI.fields.enabled'), type: 'switch' },
      { key: 'appid', label: t('adminAI.fields.appId') },
      { key: 'secret', label: t('adminAI.fields.secret'), type: 'password' },
    ],
  },
  {
    key: 'aliyun',
    title: t('adminAI.providers.aliyun'),
    fields: [
      { key: 'enabled', label: t('adminAI.fields.enabled'), type: 'switch' },
      { key: 'access_key_id', label: t('adminAI.fields.accessKeyId') },
      { key: 'access_key_secret', label: t('adminAI.fields.accessKeySecret'), type: 'password' },
    ],
  },
  {
    key: 'deepl',
    title: t('adminAI.providers.deepl'),
    fields: [
      { key: 'enabled', label: t('adminAI.fields.enabled'), type: 'switch' },
      { key: 'auth_key', label: t('adminAI.fields.authKey'), type: 'password' },
    ],
  },
])

// 餐食推荐组合层的 provider 候选（与后端白名单一致）
const MEAL_PROVIDERS = ['claude_code', 'codex', 'openai', 'anthropic']
const AI_POLICY_METHODS = ['rule', 'system_ai', 'user_ai']

const config = ref<any>(null)
const testing = ref('')
const saving = ref(false)
const saveMessage = ref('')
// 每个 provider 的测试结果在按钮旁就地显示（成功/失败 + 后端返回的 detail）
const testResult = reactive<Record<string, { ok: boolean; detail: string }>>({})
// 四个折叠面板默认全展开
const openPanels = ref<number[]>([0, 1, 2, 3])

// 组合层可选 provider：白名单 ∩ 当前「启用」开关 —— 随上方 AI provider 的开关**实时**变化，
// 而不是写死四个或按已保存的配置（保存前的勾选也要立刻生效）。
// 本地模式收窄到浏览器可直连的两个（claude_code/codex 依赖服务端 CLI）。
const enabledMealProviders = computed(() => {
  const allowed = isLocalMode.value
    ? MEAL_PROVIDERS.filter((p) => p === 'openai' || p === 'anthropic')
    : MEAL_PROVIDERS
  const providers = config.value?.ai?.providers || {}
  return allowed.filter((key) => {
    const section = providers[key]
    if (!section?.enabled) return false
    // 本地模式是浏览器直连：缺 key / 端点时组合器照样降级为规则，索性不列出来
    if (isLocalMode.value) return !!section.api_key && !!section.base_url
    return true
  })
})

const mealProviderItems = computed(() => {
  // 标签直接复用上方 provider 卡片的标题，避免再维护一份 i18n 键映射
  const titleOf = (key: string) => AI_PROVIDERS.value.find((p) => p.key === key)?.title || key
  const items = enabledMealProviders.value.map((key) => ({ title: titleOf(key), value: key }))
  const current = config.value?.meal_plan?.provider
  // 当前选择未启用时仍列出来并标注，避免下拉值「凭空消失」被静默改掉
  if (current && !items.some((item) => item.value === current)) {
    items.push({
      title: `${titleOf(current)}${t('adminAI.mealPlanProviderDisabled')}`,
      value: current,
    })
  }
  return items
})

// 所选 provider 未启用 → 后端会降级为规则组合，页面必须提示
const mealProviderDisabled = computed(() => {
  const current = config.value?.meal_plan?.provider
  return !!current && !enabledMealProviders.value.includes(current)
})

// 拍照读营养成分表：provider 留空 = 跟随餐食推荐的 provider；单独指定时只列已启用的
const scanProviderItems = computed(() => {
  const titleOf = (key: string) => AI_PROVIDERS.value.find((p) => p.key === key)?.title || key
  const items = enabledMealProviders.value.map((key) => ({ title: titleOf(key), value: key }))
  const current = config.value?.nutrition_scan?.provider
  if (current && !items.some((item) => item.value === current)) {
    items.push({
      title: `${titleOf(current)}${t('adminAI.mealPlanProviderDisabled')}`,
      value: current,
    })
  }
  const mealProvider = config.value?.meal_plan?.provider
  return [
    {
      title: t('adminAI.nutritionScanFollowMealPlan', { provider: titleOf(mealProvider) }),
      value: '',
    },
    ...items,
  ]
})

const scanProviderDisabled = computed(() => {
  const current = config.value?.nutrition_scan?.provider
  return !!current && !enabledMealProviders.value.includes(current)
})

// 每日识别次数：留空（null）= 跟随「每日 AI 次数上限」；不能用 v-model.number，清空后它会留下空串
function setScanDailyLimit(value: unknown) {
  const text = value == null ? '' : String(value).trim()
  config.value.nutrition_scan.daily_limit = text === '' || !Number.isFinite(Number(text)) ? null : Number(text)
}

// 归一化后再渲染：配置缺 meal_plan / ai_policy 区块时（旧后端序列化或本地模式旧存档）
// 模板里的 config.ai_policy.xxx 会抛 undefined，整页渲染失败。
onMounted(async () => { config.value = normalizeTranslationConfig(await getTranslationConfig()) })

// 写入某分组下某 provider 的某字段
function setField(group: 'ai' | 'machine', provider: string, field: string, value: any) {
  config.value[group].providers[provider][field] = value
}

// 测试某 provider 连接（先保存当前配置，再触发后端测试）
async function testProvider(provider: string) {
  testing.value = provider
  delete testResult[provider]
  try {
    await putTranslationConfig(config.value)
    const r: any = await testTranslationConnection(provider)
    testResult[provider] = {
      ok: !!r.ok,
      detail: r.detail || (r.ok ? t('adminAI.connectionSuccess') : t('adminAI.connectionFailed')),
    }
  } catch (e: any) {
    testResult[provider] = { ok: false, detail: e.userMessage || t('adminAI.testFailed') }
  } finally {
    testing.value = ''
  }
}

// 统一保存 AI + 机翻配置
async function save() {
  saving.value = true
  try {
    await putTranslationConfig(config.value)
    saveMessage.value = t('adminAI.saved')
  } catch (e: any) {
    saveMessage.value = e.userMessage || t('errors.unknown')
  } finally {
    saving.value = false
  }
}
</script>

<template>
  <!-- 顶部导航栏 -->
  <v-app-bar elevation="0" color="background" density="comfortable" fixed>
    <v-app-bar-nav-icon @click="toggleSidebar(isDesktop)" />
    <v-btn icon="mdi-arrow-left" variant="text" @click="goBack" />
    <v-app-bar-title class="text-h6">{{ t('adminAI.title') }}</v-app-bar-title>
  </v-app-bar>

  <v-container v-if="config" class="pa-4">
    <p class="text-caption mb-2">
      {{ isLocalMode ? t('adminAI.summaryLocal') : t('adminAI.summaryServer') }}
    </p>

    <v-expansion-panels multiple v-model="openPanels" class="my-3">
      <v-expansion-panel>
        <v-expansion-panel-title>
          <v-icon class="me-2">mdi-robot</v-icon>{{ t('adminAI.aiTranslation') }}
        </v-expansion-panel-title>
        <v-expansion-panel-text>
          <ProviderCard
            v-for="p in aiProviders"
            :key="p.key"
            :title="p.title"
            :hint="p.hint"
            :fields="p.fields"
            :values="config.ai.providers[p.key]"
            :testing="testing === p.key"
            :test-result="testResult[p.key]"
            @update:field="setField('ai', p.key, $event.field, $event.value)"
            @test="testProvider(p.key)"
          />
        </v-expansion-panel-text>
      </v-expansion-panel>

      <v-expansion-panel>
        <v-expansion-panel-title>
          <v-icon class="me-2">mdi-translate</v-icon>{{ t('adminAI.machineTranslation') }}
        </v-expansion-panel-title>
        <v-expansion-panel-text>
          <ProviderCard
            v-for="p in MT_PROVIDERS"
            :key="p.key"
            :title="p.title"
            :fields="p.fields"
            :values="config.machine.providers[p.key]"
            :testing="testing === p.key"
            :test-result="testResult[p.key]"
            @update:field="setField('machine', p.key, $event.field, $event.value)"
            @test="testProvider(p.key)"
          />
        </v-expansion-panel-text>
      </v-expansion-panel>

      <v-expansion-panel>
        <v-expansion-panel-title>
          <v-icon class="me-2">mdi-silverware-fork-knife</v-icon>{{ t('adminAI.mealPlanSection') }}
        </v-expansion-panel-title>
        <v-expansion-panel-text>
          <v-row class="pa-2">
            <v-col cols="12" sm="6">
              <v-select
                :label="t('adminAI.mealPlanProvider')"
                :items="mealProviderItems"
                v-model="config.meal_plan.provider"
                variant="outlined"
                density="compact"
                :hint="t('adminAI.mealPlanProviderHint')"
                persistent-hint
              />
              <p v-if="mealProviderDisabled" class="text-caption text-warning mt-1">
                {{ t('adminAI.mealPlanProviderDisabledHint') }}
              </p>
            </v-col>
            <v-col cols="12" sm="6">
              <v-text-field
                :label="t('adminAI.mealPlanTimeout')"
                type="number"
                v-model.number="config.meal_plan.timeout_seconds"
                variant="outlined"
                density="compact"
                :hint="t('adminAI.mealPlanTimeoutHint')"
                persistent-hint
              />
            </v-col>
          </v-row>

          <v-divider class="my-3" />
          <div class="text-subtitle-2 mb-2">{{ t('adminAI.aiPolicySection') }}</div>

          <v-row class="pa-2">
            <v-col cols="12" sm="6" md="4">
              <v-select
                :label="t('adminAI.aiPolicyDefaultMethod')"
                :items="AI_POLICY_METHODS"
                v-model="config.ai_policy.default_method"
                variant="outlined"
                density="compact"
              />
            </v-col>
            <v-col cols="12" sm="6" md="4">
              <v-text-field
                :label="t('adminAI.aiPolicyDailyLimit')"
                type="number"
                v-model.number="config.ai_policy.daily_ai_limit"
                variant="outlined"
                density="compact"
                :hint="t('adminAI.aiPolicyDailyLimitHint')"
                persistent-hint
              />
            </v-col>
          </v-row>
          <v-switch
            :label="t('adminAI.aiPolicyAllowUserChoice')"
            v-model="config.ai_policy.allow_user_choice"
            density="compact"
            hide-details
          />
          <v-switch
            :label="t('adminAI.aiPolicyAllowByok')"
            v-model="config.ai_policy.allow_byok"
            density="compact"
            hide-details
          />
          <v-switch
            :label="t('adminAI.aiPolicyAllowCustomBaseUrl')"
            v-model="config.ai_policy.allow_custom_base_url"
            density="compact"
            hide-details
          />
          <v-switch
            :label="t('adminAI.aiPolicyShowAiBadge')"
            v-model="config.ai_policy.show_ai_badge"
            density="compact"
            hide-details
          />
          <p class="text-caption text-medium-emphasis mt-2">
            {{ t('adminAI.aiPolicyNote') }}
          </p>
        </v-expansion-panel-text>
      </v-expansion-panel>

      <v-expansion-panel>
        <v-expansion-panel-title>
          <v-icon class="me-2">mdi-camera-outline</v-icon>{{ t('adminAI.nutritionScanSection') }}
        </v-expansion-panel-title>
        <v-expansion-panel-text>
          <v-switch
            :label="t('adminAI.nutritionScanEnabled')"
            v-model="config.nutrition_scan.enabled"
            density="compact"
            hide-details
            class="mb-1"
          />
          <p class="text-caption text-medium-emphasis mb-3">
            {{ t('adminAI.nutritionScanEnabledHint') }}
          </p>
          <v-row class="pa-2">
            <v-col cols="12" sm="6">
              <v-select
                :label="t('adminAI.nutritionScanProvider')"
                :items="scanProviderItems"
                v-model="config.nutrition_scan.provider"
                variant="outlined"
                density="compact"
                :hint="t('adminAI.nutritionScanProviderHint')"
                persistent-hint
              />
              <p v-if="scanProviderDisabled" class="text-caption text-warning mt-1">
                {{ t('adminAI.nutritionScanProviderDisabledHint') }}
              </p>
            </v-col>
            <v-col cols="12" sm="6">
              <v-text-field
                :label="t('adminAI.nutritionScanTimeout')"
                type="number"
                v-model.number="config.nutrition_scan.timeout_seconds"
                variant="outlined"
                density="compact"
                :hint="t('adminAI.nutritionScanTimeoutHint')"
                persistent-hint
              />
            </v-col>
            <v-col cols="12" sm="6">
              <v-text-field
                :label="t('adminAI.nutritionScanDailyLimit')"
                type="number"
                :model-value="config.nutrition_scan.daily_limit ?? ''"
                @update:model-value="setScanDailyLimit"
                variant="outlined"
                density="compact"
                :hint="t('adminAI.nutritionScanDailyLimitHint')"
                persistent-hint
              />
            </v-col>
          </v-row>
        </v-expansion-panel-text>
      </v-expansion-panel>
    </v-expansion-panels>

    <v-btn color="primary" :loading="saving" @click="save">{{ t('adminAI.saveConfig') }}</v-btn>
    <v-alert v-if="saveMessage" class="mt-3" density="compact" :text="saveMessage" />
  </v-container>
</template>
