<template>
  <v-dialog
    :model-value="modelValue"
    max-width="500"
    class="price-form-dialog"
    @update:model-value="$emit('update:modelValue', $event)"
  >
    <v-card>
      <v-card-title class="d-flex align-center pa-4">
        <v-btn icon="mdi-arrow-left" variant="text" @click="close" />
        <span class="text-h6 ms-2">{{ isEdit ? t('prices.editRecord') : t('prices.addRecord') }}</span>
        <v-spacer />
        <v-btn icon="mdi-close" variant="text" size="small" :aria-label="t('common.close')" @click="close" />
      </v-card-title>

      <v-card-text class="pa-4">
        <v-form ref="formRef">
          <!-- 商家（必填，置于商品前） -->
          <v-autocomplete
            v-model="form.merchant_id"
            :items="merchants"
            :item-title="(item: any) => item.display_name || item.name"
            item-value="id"
            :label="t('prices.merchantRequired')"
            prepend-inner-icon="mdi-store"
            variant="outlined"
            required
            :rules="[rules.required]"
            class="mb-4"
            @update:model-value="onMerchantChange"
          />

          <!-- 商品选择 -->
          <v-text-field
            v-model="form.product_name"
            :label="t('prices.productName')"
            prepend-inner-icon="mdi-magnify"
            variant="outlined"
            required
            :rules="[rules.required]"
            class="mb-4"
          />

          <!-- 价格（币种在价格右侧，显示三字母） -->
          <div class="d-flex align-center ga-2 mb-4">
            <v-text-field
              v-model="form.price"
              :label="t('prices.price')"
              type="number"
              variant="outlined"
              required
              :rules="[rules.required]"
              class="flex-grow-1"
            />
            <v-menu :close-on-content-click="true" location="bottom">
              <template #activator="{ props: menuProps }">
                <v-btn variant="text" size="x-small" class="pa-0" v-bind="menuProps" :aria-label="t('prices.selectCurrency')">{{ recordCurrency }}</v-btn>
              </template>
              <v-list density="compact">
                <v-list-item
                  v-for="c in currencies"
                  :key="c.code"
                  :title="`${c.display_name || c.name} ${c.code}`"
                  :active="recordCurrency === c.code"
                  @click="recordCurrency = c.code"
                />
              </v-list>
            </v-menu>
          </div>

          <!-- 数量和单位 -->
          <v-row class="mb-4">
            <v-col cols="6">
              <v-text-field
                v-model="form.quantity"
                :label="t('prices.quantity') + ' *'"
                type="number"
                variant="outlined"
                required
                :rules="[rules.required]"
              />
            </v-col>
            <v-col cols="6">
              <v-select
                v-model="form.unit"
                :label="t('prices.unit') + ' *'"
                :items="units"
                item-title="title"
                item-value="value"
                variant="outlined"
                required
              />
            </v-col>
          </v-row>

          <v-alert
            v-if="linkEquivalents.length > 0"
            type="info"
            variant="tonal"
            density="compact"
            class="mb-4"
          >
            <div class="text-caption mb-1">{{ t('prices.linkedEquivalents') }}</div>
            <div v-for="(eq, idx) in linkEquivalents" :key="idx" class="text-caption">
              ≈ {{ formatMoney(eq.unitPrice, recordCurrency) }} / {{ eq.unit }}
              <span class="text-medium-emphasis">（{{ eq.productName || '—' }}）</span>
            </div>
          </v-alert>

          <!-- 计入支出 -->
          <v-checkbox
            v-model="form.is_purchase"
            :label="t('prices.countExpense')"
            color="primary"
            density="comfortable"
            class="mb-4"
          />

          <!-- 记录时间 -->
          <v-text-field
            v-model="form.record_date"
            :label="t('prices.recordedAt')"
            prepend-inner-icon="mdi-calendar"
            type="date"
            variant="outlined"
          />
        </v-form>
      </v-card-text>

      <!-- 底部操作按钮（所有屏幕尺寸） -->
      <v-card-actions class="pa-4 pt-0">
        <v-spacer />
        <v-btn variant="text" @click="close">{{ t('prices.cancel') }}</v-btn>
        <v-btn
          color="primary"
          variant="elevated"
          :loading="saving"
          @click="save"
        >
          {{ t('prices.save') }}
        </v-btn>
      </v-card-actions>
    </v-card>
  </v-dialog>
</template>

<script setup lang="ts">
import { useI18n } from 'vue-i18n'
import { useUserUnits } from '@/composables/useUserUnits'
const { priceUnitName } = useUserUnits()
import { ref, reactive, watch, computed, onMounted } from 'vue'
import { api } from '@/api'
import { fetchAllMerchants } from '@/api/merchants'
import type { PriceRecord } from '@/types'
import { getLocalDateString } from '@/utils/timezone'
import { loadCurrencies, formatMoney } from '@/utils/currency'
import { fallbackPriceUnitValues, localizedUnitLabel } from '@/utils/localDisplay'
import { loadEntityUnitOptions, fetchProductSpec, loadUnitInfoIndex } from '@/utils/entityUnits'
import type { UnitOption } from '@/utils/entityUnits'
import { defaultRecordQuantity } from '@/utils/pricePrefill'
import {
  buildLinkEquivalents,
  mergeLinkUnits,
  type EntityQuantityLink,
} from '@/utils/entityLinks'

const { t } = useI18n()
interface Props {
  modelValue: boolean
  record?: PriceRecord
  /** 可选：已知的商品 id，用于合并该商品（及其关联原料）的自定义单位。 */
  productId?: number | null
}

interface Emits {
  (e: 'update:modelValue', value: boolean): void
  (e: 'save', record: PriceRecord): void
}

const props = defineProps<Props>()
const emit = defineEmits<Emits>()

const isEdit = computed(() => !!props.record)

const form = reactive({
  product_name: '',
  price: '',
  quantity: 1,
  unit: priceUnitName.value,
  merchant_name: '',
  merchant_id: null as number | null,
  is_purchase: true,
  record_date: getLocalDateString(),
})

const merchants = ref<{ id: number; name: string; default_currency?: string | null; effective_currency?: string | null }[]>([])
const currencies = ref<any[]>([])
const recordCurrency = ref<string>('CNY')
const formRef = ref()

// 单位选项（从 API 动态加载）
const units = ref<Array<{ title: string; value: string }>>([])
const entityLinks = ref<EntityQuantityLink[]>([])

const linkEquivalents = computed(() =>
  entityLinks.value.flatMap(link => buildLinkEquivalents(
    link,
    form.price,
    form.quantity,
    form.unit,
  )),
)

// 可用于加载自定义单位的商品 id（props 显式传入，或记录自带 product_id）
const effectiveProductId = computed<number | null>(() => {
  const explicit = props.productId
  if (typeof explicit === 'number' && explicit > 0) return explicit
  const fromRecord = (props.record as any)?.product_id
  return typeof fromRecord === 'number' && fromRecord > 0 ? fromRecord : null
})

// 全局单位基准：实体自定义单位每次都从这份基准重建，避免上一个商品的单位残留
let baseUnitsPromise: Promise<UnitOption[]> | null = null
const ensureBaseUnits = (): Promise<UnitOption[]> => {
  if (!baseUnitsPromise) {
    baseUnitsPromise = (async () => {
      let base: UnitOption[]
      try {
        const res = await api.get('/units/', { params: { limit: 500 } })
        const unitList = res.items || res || []
        base = unitList.map((u: any) => ({
          title: localizedUnitLabel(u.abbreviation),
          value: u.abbreviation,
        }))
        if (base.length === 0) {
          base = fallbackPriceUnitValues().map((value) => ({
            title: localizedUnitLabel(value),
            value,
          }))
        }
      } catch (e) {
        base = fallbackPriceUnitValues().map((value) => ({
          title: localizedUnitLabel(value),
          value,
        }))
      }
      return base
    })()
  }
  return baseUnitsPromise
}

// 加载全局单位列表
const loadUnits = async () => {
  units.value = [...(await ensureBaseUnits())]
}

// 加载实体自定义单位（商品自身 + 关联原料回退；每次从全局基准重建）
let entityUnitsSequence = 0
const loadEntityUnits = async (productId: number | null) => {
  const sequence = ++entityUnitsSequence
  const base = await ensureBaseUnits()
  const options = await loadEntityUnitOptions('product', productId, { baseOptions: base })
  let links: EntityQuantityLink[] = []
  if (productId) {
    try {
      const res = await api.get(`/entities/product/${productId}/quantity-links`, {
        params: { include_prices: true },
      })
      links = res?.items || []
    } catch {
      links = []
    }
  }
  if (sequence !== entityUnitsSequence) return
  entityLinks.value = links
  units.value = mergeLinkUnits(options, links)
}

const loadMerchants = async () => {
  try {
    merchants.value = (await fetchAllMerchants()) as typeof merchants.value
  } catch {
    merchants.value = []
  }
}

const applyCurrency = (code: string) => {
  recordCurrency.value = code || 'CNY'
}

const onMerchantChange = async (val: number | null) => {
  const m = merchants.value.find((x) => x.id === val)
  form.merchant_name = m?.name || ''
  await applyCurrency(m?.default_currency || m?.effective_currency || 'CNY')
}

onMounted(() => {
  loadUnits()
  loadMerchants()
  loadCurrencies().then((list) => { currencies.value = list }).catch(() => {})
})

// 有商品 id 时合并该商品（及关联原料）的自定义单位；无商品 id 时回到全局单位。
// 同时做数量预填：商品规格 > 1 个记价偏好单位折算 > 1（编辑既有记录不动数量）。
let specPrefillSequence = 0
const applySpecPrefill = async (productId: number | null) => {
  if (!productId || props.record) return
  const sequence = ++specPrefillSequence
  const [spec, unitIndex] = await Promise.all([fetchProductSpec(productId), loadUnitInfoIndex()])
  if (sequence !== specPrefillSequence) return
  if (effectiveProductId.value !== productId || props.record) return
  form.quantity = defaultRecordQuantity({
    spec,
    currentUnit: form.unit,
    prefUnitName: priceUnitName.value,
    unitIndex,
  })
}
watch(effectiveProductId, (productId) => {
  loadEntityUnits(productId)
  applySpecPrefill(productId)
}, { immediate: true })

const saving = ref(false)

const rules = {
  required: (value: any) => !!value || t('prices.fieldRequired'),
}

// 监听 record 变化，填充表单
watch(() => props.record, (newRecord) => {
  if (newRecord) {
    form.product_name = newRecord.product_name
    form.price = newRecord.price.toString()
    form.quantity = newRecord.quantity
    form.unit = newRecord.unit
    form.merchant_name = newRecord.merchant_name || ''
    form.merchant_id = newRecord.merchant_id ?? null
    void applyCurrency(newRecord.currency || 'CNY')
    form.is_purchase = true
    form.record_date = newRecord.record_date.split('T')[0]
  } else {
    resetForm()
  }
}, { immediate: true })

const resetForm = () => {
  form.product_name = ''
  form.price = ''
  form.quantity = 1
  form.unit = priceUnitName.value
  form.merchant_name = ''
  form.merchant_id = null
  form.is_purchase = true
  recordCurrency.value = 'CNY'
  form.record_date = getLocalDateString()
}

const close = () => {
  emit('update:modelValue', false)
  resetForm()
}

const save = async () => {
  if (formRef.value) {
    const { valid } = await formRef.value.validate()
    if (!valid) return
  }
  const record: PriceRecord = {
    id: props.record?.id || Date.now(),
    product_name: form.product_name,
    price: parseFloat(form.price),
    quantity: form.quantity,
    unit: form.unit,
    merchant_name: form.merchant_name || undefined,
    record_date: new Date(form.record_date).toISOString(),
    created_at: props.record?.created_at || new Date().toISOString(),
    currency: recordCurrency.value,
    exchange_rate: props.record?.exchange_rate ?? 1,
    user_currency: props.record?.user_currency || 'CNY',
    merchant_id: form.merchant_id ?? null,
  }

  emit('save', record)
  close()
}
</script>

<style>
/* 移动端全屏显示对话框 */
@media (max-width: 959px) {
  .price-form-dialog .v-overlay__content {
    max-width: 100% !important;
    width: 100% !important;
    height: 100% !important;
    max-height: 100% !important;
    margin: 0 !important;
  }

  .price-form-dialog .v-card {
    height: 100%;
    border-radius: 0;
  }
}
</style>
