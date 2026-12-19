<template>
  <v-dialog v-model="show" max-width="500" persistent>
    <v-card>
      <v-card-title class="d-flex align-center pa-4">
        <span class="text-h6">{{ t('prices.recordPrice') }}{{ displayProductName ? ' - ' + displayProductName : '' }}</span>
        <v-spacer />
        <v-btn icon="mdi-close" variant="text" size="small" :aria-label="t('common.close')" @click="close" />
      </v-card-title>
      <v-card-text>
        <v-form ref="formRef" v-model="formValid">
          <!-- 商家（必填，置于商品前） -->
          <v-autocomplete
            v-model="form.merchant_id"
            :items="merchantOptions"
            :item-title="(item: any) => item.display_name || item.name"
            item-value="id"
            :label="t('prices.merchantRequired')"
            variant="outlined"
            :rules="[(v: any) => !!v || t('prices.chooseMerchant')]"
            class="mb-4"
            @update:model-value="onMerchantChange"
          />

          <!-- 商品选择（原料页使用） -->
          <v-select
            v-if="products && products.length > 0"
            v-model="selectedProductId"
            :items="products"
            :item-title="(item: any) => item.display_name || item.name"
            item-value="id"
            :label="t('prices.product')"
            variant="outlined"
            :rules="[(v: any) => !!v || t('prices.chooseProduct')]"
            class="mb-4"
          />

          <!-- 价格（币种在价格右侧，显示三字母） -->
          <div class="d-flex align-center ga-2 mb-4">
            <v-text-field
              v-model.number="form.price"
              :label="t('prices.priceWithoutStar')"
              variant="outlined"
              type="number"
              :rules="priceRules"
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

          <v-row>
            <v-col cols="6">
              <v-text-field
                v-model.number="form.original_quantity"
                :label="t('prices.quantity')"
                variant="outlined"
                type="number"
                :rules="quantityRules"
              />
            </v-col>
            <v-col cols="6">
              <v-select
                v-model="form.original_unit"
                :items="unitOptions"
                :label="t('prices.unit')"
                variant="outlined"
                :rules="unitRules"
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

          <v-checkbox
            v-model="form.is_purchase"
            :label="t('prices.countExpense')"
            color="primary"
            density="comfortable"
            class="mb-4"
          >
            <template #append>
              <v-tooltip location="top">
                <template #activator="{ props: tooltipProps }">
                  <v-icon v-bind="tooltipProps" size="small" color="grey">mdi-help-circle</v-icon>
                </template>
                <span>{{ t('prices.countExpenseTooltip') }}</span>
              </v-tooltip>
            </template>
          </v-checkbox>

          <v-text-field
            v-model="form.recorded_at"
            :label="t('prices.recordedAtOptional')"
            variant="outlined"
            type="datetime-local"
            class="mb-4"
          />

          <v-textarea
            v-model="form.notes"
            :label="t('prices.notesOptional')"
            variant="outlined"
            rows="2"
          />
        </v-form>
      </v-card-text>
      <v-alert v-if="saveError" type="error" variant="tonal" class="mx-4 mb-2" closable @click:close="saveError = ''">
        {{ saveError }}
      </v-alert>
      <v-card-actions>
        <v-spacer />
        <v-btn @click="close">{{ t('prices.cancel') }}</v-btn>
        <v-btn color="primary" :loading="saving" :disabled="!formValid" @click="save">{{ t('prices.add') }}</v-btn>
      </v-card-actions>
    </v-card>
  </v-dialog>
</template>

<script setup lang="ts">
import { useI18n } from 'vue-i18n'
import { useUserUnits } from '@/composables/useUserUnits'
const { priceUnitName } = useUserUnits()
// 列表模式下行对象可能自带规格字段（列表接口已返回）；类型放宽以便读取
type SpecAwareProductOption = ProductOption & { spec_amount?: number | string | null; spec_unit_name?: string | null }
import { ref, computed, watch, nextTick } from 'vue'
import { api } from '@/api'
import { fetchAllMerchants } from '@/api/merchants'
import { getErrorMessage } from '@/utils/errorHandler'
import { getLocalDateTimeString, formatToLocalDateTimeShort } from '@/utils/timezone'
import { loadCurrencies, formatMoney } from '@/utils/currency'
import { loadEntityUnitOptions, loadGlobalUnitOptions, fetchEntityDefaultUnitName, fetchProductSpec, loadUnitInfoIndex } from '@/utils/entityUnits'
import { defaultRecordQuantity } from '@/utils/pricePrefill'
import type { UnitOption } from '@/utils/entityUnits'
import {
  buildLinkEquivalents,
  mergeLinkUnits,
  type EntityQuantityLink,
} from '@/utils/entityLinks'
import { CHINESE_JIN_NAME, CHINESE_LIANG_NAME, CHINESE_PIECE_NAME } from '@/data/localValues'

const { t } = useI18n()

interface Merchant {
  id: number
  name: string
  default_currency?: string | null
  effective_currency?: string | null
}

interface ProductOption {
  id: number
  name: string
}

const props = defineProps<{
  modelValue: boolean
  productId: number | null
  productName: string
  defaultUnit?: string
  products?: ProductOption[]
}>()

const emit = defineEmits<{
  (e: 'update:modelValue', value: boolean): void
  (e: 'saved'): void
}>()

const show = ref(false)
const saving = ref(false)
const saveError = ref('')
const formRef = ref()
const formValid = ref(false)
const merchantOptions = ref<Merchant[]>([])
const currencies = ref<any[]>([])
const recordCurrency = ref<string>('CNY')

// 商品选择（原料页使用）
const selectedProductId = ref<number | null>(null)

const displayProductName = computed(() => {
  if (props.products && props.products.length > 0) {
    return props.products.find(p => p.id === selectedProductId.value)?.name || ''
  }
  return props.productName
})

const form = ref({
  price: null as number | null,
  original_quantity: 1 as number,
  original_unit: priceUnitName.value,
  merchant_id: null as number | null,
  recorded_at: '',
  notes: '',
  is_purchase: true,
})

// 单位选项（从 API 动态加载）
const unitOptions = ref<UnitOption[]>([])
const entityLinks = ref<EntityQuantityLink[]>([])

const linkEquivalents = computed(() =>
  entityLinks.value.flatMap(link => buildLinkEquivalents(
    link,
    form.value.price,
    form.value.original_quantity,
    form.value.original_unit,
  )),
)

// 基本单位列表（API 加载失败时的回退）
const FALLBACK_UNITS = computed(() => [
  { title: t('prices.units.gram'), value: 'g' },
  { title: t('prices.units.hundredGrams'), value: '100g' },
  { title: t('prices.units.kilogram'), value: 'kg' },
  { title: t('prices.units.jin'), value: CHINESE_JIN_NAME },
  { title: t('prices.units.liang'), value: CHINESE_LIANG_NAME },
  { title: t('prices.units.milliliter'), value: 'ml' },
  { title: t('prices.units.liter'), value: 'L' },
  { title: t('prices.units.piece'), value: CHINESE_PIECE_NAME },
])

// 当前对话框对应的商品（列表模式取所选商品，否则取 props.productId）
const currentProductId = computed<number | null>(() => {
  if (props.products && props.products.length > 0) return selectedProductId.value
  return props.productId ?? null
})

// 全局单位基准：每次重建实体单位列表都从这份基准出发，
// 避免切换商品后残留上一个商品的自定义单位
let baseUnitsPromise: Promise<UnitOption[]> | null = null
const ensureBaseUnits = (): Promise<UnitOption[]> => {
  if (!baseUnitsPromise) {
    baseUnitsPromise = loadGlobalUnitOptions(FALLBACK_UNITS.value)
  }
  return baseUnitsPromise
}

// 加载全局单位列表
const loadUnits = async () => {
  unitOptions.value = [...(await ensureBaseUnits())]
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
  unitOptions.value = mergeLinkUnits(options, links)
}

// 选中商品（或带着商品打开对话框）后，把单位切到该商品（或其关联原料）的默认单位。
// 读取失败 / 没有默认单位时保持 resetForm 预填的值。
let defaultUnitSequence = 0
const applyEntityDefaultUnit = async (productId: number | null) => {
  if (!productId) return
  const sequence = ++defaultUnitSequence
  const unit = await fetchEntityDefaultUnitName('product', productId)
  if (sequence !== defaultUnitSequence) return
  if (currentProductId.value !== productId) return   // 期间又换了商品
  if (unit) form.value.original_unit = unit
  // 数量预填：规格 > 1 个记价偏好单位折算 > 1。
  // 列表模式优先用列表行自带的规格（免再拉详情），否则查商品详情。
  const rowProduct = (props.products || []).find((p: any) => p?.id === productId) as SpecAwareProductOption | undefined
  const spec = rowProduct?.spec_amount != null
    ? { amount: Number(rowProduct.spec_amount), unitName: rowProduct?.spec_unit_name || null }
    : await fetchProductSpec(productId)
  const unitIndex = await loadUnitInfoIndex()
  if (sequence !== defaultUnitSequence) return
  if (currentProductId.value !== productId) return
  form.value.original_quantity = defaultRecordQuantity({
    spec,
    currentUnit: form.value.original_unit,
    prefUnitName: priceUnitName.value,
    unitIndex,
  })
}

const priceRules = [(v: number | null) => v !== null && v > 0 || t('prices.validPrice')]
const quantityRules = [(v: number | null) => v !== null && v > 0 || t('prices.validQuantity')]
const unitRules = [(v: string) => !!v || t('prices.chooseUnit')]

const SESSION_KEYS = {
  MERCHANT_ID: 'price_form_merchant_id',
  IS_PURCHASE: 'price_form_is_purchase',
} as const

const loadSessionMemory = () => {
  const savedMerchantId = sessionStorage.getItem(SESSION_KEYS.MERCHANT_ID)
  const savedIsPurchase = sessionStorage.getItem(SESSION_KEYS.IS_PURCHASE)
  return {
    merchantId: savedMerchantId ? parseInt(savedMerchantId, 10) : null,
    isPurchase: savedIsPurchase ? savedIsPurchase === 'true' : true,
  }
}

const saveSessionMemory = () => {
  if (form.value.merchant_id !== null && form.value.merchant_id !== undefined) {
    sessionStorage.setItem(SESSION_KEYS.MERCHANT_ID, form.value.merchant_id.toString())
  }
  sessionStorage.setItem(SESSION_KEYS.IS_PURCHASE, String(form.value.is_purchase))
}

const loadMerchants = async () => {
  try {
    merchantOptions.value = (await fetchAllMerchants()) as Merchant[]
    await applyMerchantCurrency(form.value.merchant_id)
  } catch (e: any) {
    console.error('Failed to load merchants', e)
  }
}

const applyMerchantCurrency = (merchantId: number | null) => {
  const m = merchantOptions.value.find((x) => x.id === merchantId)
  recordCurrency.value = m?.default_currency || m?.effective_currency || 'CNY'
}

const onMerchantChange = (val: number | null) => {
  applyMerchantCurrency(val)
}

const resetForm = () => {
  const sessionMemory = loadSessionMemory()
  selectedProductId.value = props.productId
  form.value = {
    price: null,
    original_quantity: 1,
    original_unit: props.defaultUnit || priceUnitName.value,
    merchant_id: sessionMemory.merchantId,
    recorded_at: getLocalDateTimeString(),
    notes: '',
    is_purchase: sessionMemory.isPurchase,
  }
  recordCurrency.value = 'CNY'
  nextTick(() => formRef.value?.resetValidation())
}

watch(() => props.modelValue, (val) => {
  show.value = val
  if (val) {
    resetForm()
    loadMerchants()
    loadCurrencies().then((list) => { currencies.value = list }).catch(() => {})
    loadUnits().then(() => {
      // 列表模式下由 selectedProductId 变化触发；此处覆盖直接 props.productId 的场景
      loadEntityUnits(currentProductId.value)
      applyEntityDefaultUnit(currentProductId.value)
    })
  }
})

watch(show, (val) => {
  emit('update:modelValue', val)
})

// 监听商品选择，重建实体自定义单位（清空商品时回到全局单位）并套用默认单位
watch(currentProductId, (newId) => {
  if (!show.value) return
  loadEntityUnits(newId)
  applyEntityDefaultUnit(newId)
})

const close = () => {
  show.value = false
  saveError.value = ''
}

const save = async () => {
  if (!formRef.value?.validate()) return

  const productId = props.products ? selectedProductId.value : props.productId
  if (!productId) return

  saving.value = true
  try {
    const data: Record<string, any> = {
      product_id: productId,
      price: form.value.price,
      original_quantity: form.value.original_quantity,
      original_unit: form.value.original_unit,
      merchant_id: form.value.merchant_id,
      currency: recordCurrency.value,
      notes: form.value.notes || null,
      record_type: form.value.is_purchase ? 'purchase' : 'price',
    }

    if (form.value.recorded_at) {
      data.recorded_at = new Date(form.value.recorded_at).toISOString()
    }

    await api.post('/products', data)
    saveSessionMemory()
    close()
    emit('saved')
  } catch (e: any) {
    console.error('Failed to save record', e)
    saveError.value = getErrorMessage(e, t('prices.saveFailed'))
  } finally {
    saving.value = false
  }
}
</script>
