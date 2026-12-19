<template>
  <!-- 顶部导航栏 - 移到 container 外面以便固定 -->
  <v-app-bar elevation="0" color="background" density="comfortable" fixed>
    <v-app-bar-nav-icon @click="toggleSidebar(isDesktop)" />
    <v-app-bar-title class="text-h6">{{ t('prices.title') }}</v-app-bar-title>
    <template #append>
      <CalcContextMenu />
      <v-btn icon="mdi-refresh" variant="text" :loading="loading" @click="loadRecords" />
      <v-btn icon="mdi-lightning-bolt" variant="text" @click="$router.push('/prices/quick-fill')" />
    </template>
  </v-app-bar>

  <v-container fluid class="pa-4 list-grid-container">
    <div class="d-flex ga-2 mb-4 align-center">
      <v-text-field
        v-model="searchQuery"
        :label="t('prices.searchProducts')"
        prepend-inner-icon="mdi-magnify"
        variant="outlined"
        density="compact"
        hide-details
        clearable
        class="flex-grow-1"
        @update:model-value="debouncedSearch"
      />
      <FilterBar
        :filters="priceFilters"
        :mobile="mdAndDown"
        @change="onFilterChange"
      />
    </div>

    <v-progress-circular v-if="loading" indeterminate color="primary" class="ma-4" />

    <v-alert v-else-if="error" type="error" class="mb-4">
      {{ error }}
      <template #append>
        <v-btn variant="text" @click="loadRecords">{{ t('prices.retry') }}</v-btn>
      </template>
    </v-alert>

    <template v-else>
      <!-- 移动端：列表样式 -->
      <v-card v-if="smAndDown" elevation="0">
        <v-list lines="three">
          <v-list-item v-for="record in records" :key="record.id"
             @click="goToProduct(record)">
            <template #prepend>
              <v-avatar color="primary" size="40">
                <span class="text-white">{{ record.product_name?.charAt(0) }}</span>
              </v-avatar>
            </template>

            <v-list-item-title>{{ record.product_name }}</v-list-item-title>
            <v-list-item-subtitle>
              <PriceWithConvert :price="record.price" :currency="record.currency || 'CNY'" :exchange-rate="record.exchange_rate" /> / {{ formatQuantity(record.original_quantity, localeStore.effectiveFormatLocale) }} {{ record.original_unit }}<template v-if="massJinNote(record.original_quantity, record.original_unit)"> <span class="text-medium-emphasis">{{ t('prices.jinAnnotation', { value: massJinNote(record.original_quantity, record.original_unit) }) }}</span></template>
            </v-list-item-subtitle>
            <v-list-item-subtitle>
              <span v-if="record.merchant_id"
                    class="text-primary cursor-pointer"
                    @click.stop="goToMerchant(record)">
                {{ record.merchant_name }}
              </span>
              <span v-else class="text-medium-emphasis">{{ t('prices.unknownMerchant') }}</span>
            </v-list-item-subtitle>
            <v-list-item-subtitle>
              {{ formatToLocalDateTimeShort(record.recorded_at) }}
            </v-list-item-subtitle>

            <template #append>
              <v-btn icon="mdi-tag-multiple" size="small" variant="text" class="me-1" @click.stop="openRecordAgainDialog(record)" />
              <v-btn icon="mdi-pencil" size="small" variant="text" color="primary" class="me-1" @click.stop="openEditDialog(record)" />
              <v-btn icon="mdi-delete" size="small" variant="text" color="error" @click.stop="deleteRecord(record.id)" />
            </template>
          </v-list-item>

          <v-list-item v-if="records.length === 0">
            <v-list-item-title class="text-center">{{ t('prices.noRecords') }}</v-list-item-title>
          </v-list-item>
        </v-list>
      </v-card>

      <!-- 桌面端：卡片网格 -->
      <v-row v-else>
        <v-col
          v-for="record in records"
          :key="record.id"
          cols="12"
          sm="6"
          md="4"
          lg="3"
          xl="2"
        >
          <v-card elevation="0" class="list-grid-card cursor-pointer"
                 @click="goToProduct(record)">
            <v-card-text>
              <div class="d-flex align-center mb-2">
                <v-avatar color="primary" size="40" class="me-3">
                  <span class="text-white">{{ record.product_name?.charAt(0) }}</span>
                </v-avatar>
                <div class="text-body-2 font-weight-medium text-truncate">{{ record.product_name }}</div>
              </div>
              <div class="text-h6 font-weight-bold text-tertiary mb-1">
                <PriceWithConvert :price="record.price" :currency="record.currency || 'CNY'" :exchange-rate="record.exchange_rate" /> / {{ formatQuantity(record.original_quantity, localeStore.effectiveFormatLocale) }} {{ record.original_unit }}<template v-if="massJinNote(record.original_quantity, record.original_unit)"> <span class="text-medium-emphasis">{{ t('prices.jinAnnotation', { value: massJinNote(record.original_quantity, record.original_unit) }) }}</span></template>
              </div>
              <div class="d-flex flex-wrap align-center ga-2">
                <v-chip size="x-small"
                        :color="record.merchant_id ? 'primary' : 'default'"
                        :variant="record.merchant_id ? 'tonal' : 'outlined'"
                        @click.stop="goToMerchant(record)">
                  <v-icon start size="x-small">mdi-store</v-icon>
                  {{ record.merchant_name || t('prices.unknownMerchant') }}
                </v-chip>
                <span class="text-caption text-medium-emphasis">
                  {{ formatToLocalDateTimeShort(record.recorded_at) }}
                </span>
              </div>
            </v-card-text>
            <v-divider />
            <v-card-actions>
              <v-spacer />
              <v-btn icon="mdi-tag-multiple" size="small" variant="text" @click.stop="openRecordAgainDialog(record)" />
              <v-btn icon="mdi-pencil" size="small" variant="text" color="primary" @click.stop="openEditDialog(record)" />
              <v-btn icon="mdi-delete" size="small" variant="text" color="error" @click.stop="deleteRecord(record.id)" />
            </v-card-actions>
          </v-card>
        </v-col>

        <v-col v-if="records.length === 0" cols="12">
          <div class="text-center py-8 text-medium-emphasis">{{ t('prices.noRecords') }}</div>
        </v-col>
      </v-row>
    </template>

    <div v-if="total > 0" class="d-flex flex-wrap justify-center align-center ga-2 py-4">
      <v-pagination
        :model-value="currentPage"
        :length="totalPages"
        :total-visible="totalVisible"
        rounded="circle"
        density="comfortable"
        @update:model-value="onPageChange"
      />
      <div class="d-flex align-center ga-2">
        <v-select
          v-model="pageSize"
          :items="[10, 20, 50, 100]"
          :label="t('prices.perPage')"
          variant="outlined"
          density="compact"
          hide-details
          style="max-width: 90px"
          @update:model-value="handlePageSizeChange"
        />
        <span class="text-caption text-medium-emphasis">{{ t('prices.totalCount', { count: total }) }}</span>
      </div>
    </div>

    <!-- FAB 浮动添加按钮 -->
    <v-btn
      icon="mdi-plus"
      color="primary"
      size="large"
      elevation="8"
      class="position-fixed"
      style="bottom: 80px; inset-inline-end: 24px"
      @click="openAddDialog"
    />

    <!-- 添加/编辑价格记录对话框 -->
    <v-dialog v-model="showDialog" max-width="500" persistent>
      <v-card>
        <v-overlay
          :model-value="barcodeLookupLoading"
          contained
          scrim="grey lighten-2"
          class="align-center justify-center"
          style="border-radius: inherit"
        >
          <div class="text-center">
            <v-progress-circular indeterminate color="primary" size="48" />
            <div class="text-body-2 mt-3 text-grey-darken-2">{{ t('prices.barcodeLookup') }}</div>
          </div>
        </v-overlay>
        <v-card-title class="d-flex align-center pa-4">
          <span class="text-h6">{{ isEditing ? t('prices.editRecord') : t('prices.addRecord') }}</span>
          <v-spacer />
          <v-btn icon="mdi-close" variant="text" size="small" :aria-label="t('common.close')" @click="closeDialog" />
        </v-card-title>
        <v-card-text>
          <v-form ref="formRef" v-model="formValid">
            <!-- 商家（置于商品前） -->
            <v-autocomplete
              v-model="form.merchant_id"
              :items="merchantOptions"
              :item-title="(item: any) => item.display_name || item.name"
              item-value="id"
              :label="t('prices.merchantOptional')"
              variant="outlined"
              clearable
              class="mb-4"
              @update:model-value="onMerchantChange"
            />

            <!-- 商品名称（带自动完成） -->
            <v-autocomplete
              v-model="selectedProduct"
              :search="productSearch"
              @update:search="onProductSearchUpdate"
              :items="productSuggestions"
              :loading="productLoading"
              :item-title="(item: any) => item.display_name || item.name"
              item-value="id"
              :label="t('prices.productName')"
              variant="outlined"
              :rules="productIdRules"
              :no-data-text="productSearch ? t('prices.noProductFoundCreate') : t('prices.inputProductSearch')"
              clearable
              auto-select-first
              return-object
              hide-selected
              :custom-filter="() => true"
              class="mb-4"
            >
              <template #append-inner>
                <v-btn
                  v-if="barcodeLookupLoading"
                  icon="mdi-loading"
                  size="small"
                  variant="text"
                  disabled
                />
                <v-btn
                  v-else
                  icon="mdi-barcode-scan"
                  size="small"
                  variant="text"
                  :aria-label="t('prices.scanProduct')"
                  :disabled="isEditing"
                  @click="scannerOpen = true"
                />
              </template>
              <template #item="{ props, item }">
                <v-list-item v-bind="props">
                  <template #subtitle>
                    <span v-if="item.raw.matched_alias" class="text-caption">
                      {{ t('prices.alias', { name: item.raw.matched_alias }) }}
                    </span>
                    <span v-else-if="item.raw.ingredient_name" class="text-caption">
                      {{ item.raw.ingredient_name }}
                    </span>
                  </template>
                </v-list-item>
              </template>
            </v-autocomplete>

            <!-- 未选择现有商品且有搜索词：提示将按名称创建，并提供「新增商品」入口（补全品牌/关联原料等信息） -->
            <v-alert
              v-if="!form.product_id && productSearch"
              density="compact"
              type="info"
              variant="tonal"
              class="mb-4"
            >
              <template #text>
                {{ t('prices.willCreateProductNamed', { name: productSearch }) }}
              </template>
              <template #append>
                <v-btn
                  size="small"
                  variant="tonal"
                  color="primary"
                  :aria-label="t('prices.createProduct')"
                  @click="goCreateProductByName"
                >
                  {{ t('prices.createProduct') }}
                </v-btn>
              </template>
            </v-alert>

            <!-- 价格（币种在价格右侧，显示三字母） -->
            <div class="d-flex align-center ga-2 mb-4">
              <v-text-field
                v-model.number="form.price"
                :label="t('prices.price')"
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

            <!-- 数量和单位 -->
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

            <!-- 计入支出复选框 -->
            <v-checkbox
              v-model="form.is_purchase"
              :label="t('prices.countExpense')"
              color="primary"
              density="comfortable"
              class="mb-4"
            >
              <template #append>
                <v-tooltip location="top">
                  <template #activator="{ props }">
                    <v-icon v-bind="props" size="small" color="grey">mdi-help-circle</v-icon>
                  </template>
                  <span>{{ t('prices.countExpenseTooltip') }}</span>
                </v-tooltip>
              </template>
            </v-checkbox>

            <!-- 记录时间 -->
            <v-text-field
              v-model="form.recorded_at"
              :label="t('prices.recordedAtOptional')"
              variant="outlined"
              type="datetime-local"
              class="mb-4"
            />

            <!-- 备注 -->
            <v-textarea
              v-model="form.notes"
              :label="t('prices.notesOptional')"
              variant="outlined"
              rows="2"
            />
          </v-form>
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn @click="closeDialog">{{ t('prices.cancel') }}</v-btn>
          <v-btn color="primary" :loading="saving" :disabled="!formValid" @click="saveRecord">
            {{ isEditing ? t('prices.save') : t('prices.add') }}
          </v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>
    <BarcodeScannerDialog v-model="scannerOpen" @detected="handleScannedBarcode" />
    <v-dialog v-model="createProductDialog" max-width="420">
      <v-card>
        <v-card-title>{{ t('prices.notFoundLocalProduct') }}</v-card-title>
        <v-card-text>
          <div class="text-body-2">{{ t('prices.barcode') }}：{{ createProductData.barcode }}</div>
          <div v-if="createProductData.name" class="text-body-2">{{ t('prices.name') }}：{{ createProductData.name }}</div>
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="createProductDialog = false">{{ t('prices.cancel') }}</v-btn>
          <v-btn color="primary" variant="text" @click="goCreateProduct">{{ t('prices.createProduct') }}</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>
    <v-snackbar v-model="snackbar.show" :color="snackbar.color" :timeout="4000" location="top">
      {{ snackbar.message }}
    </v-snackbar>
  </v-container>
</template>

<script setup lang="ts">
import { useI18n } from 'vue-i18n'
import { useUserUnits } from '@/composables/useUserUnits'
import CalcContextMenu from '@/components/layout/CalcContextMenu.vue'
const { priceUnitName, massJinNote } = useUserUnits()
import { nextTick, ref, computed, onMounted, onUnmounted, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useDisplay } from 'vuetify'
import { api } from '@/api'
import { fetchAllMerchants } from '@/api/merchants'
import { getErrorMessage } from '@/utils/errorHandler'
import { useMobileDrawerControl } from '@/composables/useMobileDrawer'
import FilterBar from '@/components/common/FilterBar.vue'
import type { FilterConfig } from '@/components/common/FilterBar.vue'
import { formatToLocalDateTimeShort } from '@/utils/timezone'
import { useConfirmDialog } from '@/composables/useConfirmDialog'
import BarcodeScannerDialog from '@/components/common/BarcodeScannerDialog.vue'
import PriceWithConvert from '@/components/prices/PriceWithConvert.vue'
import { lookupBarcode } from '@/utils/barcodeLookup'
import { loadCurrencies } from '@/utils/currency'
import { CHINESE_JIN_NAME, CHINESE_LIANG_NAME, CHINESE_PIECE_NAME } from '@/data/localValues'
import { formatQuantity } from '@/utils/format'
import { loadEntityUnitOptions, loadGlobalUnitOptions, fetchEntityDefaultUnitName, fetchProductSpec, loadUnitInfoIndex } from '@/utils/entityUnits'
import { defaultRecordQuantity } from '@/utils/pricePrefill'
import type { UnitOption } from '@/utils/entityUnits'
import { useLocaleStore } from '@/stores/locale'

const { t } = useI18n()
const { ask } = useConfirmDialog()
const localeStore = useLocaleStore()

const route = useRoute()
const router = useRouter()
const { isDesktop, toggleSidebar } = useMobileDrawerControl()
const { smAndDown, mdAndDown, md, lgAndUp } = useDisplay()

// 跳转：点记录整体 → 商品明细
const goToProduct = (record: PriceRecord) => {
  if (!record.product_id) return
  router.push(`/data/products/${record.product_id}`)
}

// 跳转：点记录内商家 → 商家详情
const goToMerchant = (record: PriceRecord) => {
  if (!record.merchant_id) return
  router.push(`/data/merchants/${record.merchant_id}`)
}

interface PriceRecord {
  id: number
  product_id: number
  product_name: string
  merchant_id?: number
  merchant_name?: string
  price: number | string
  currency?: string
  exchange_rate?: number | null
  original_quantity: number
  original_unit: string
  recorded_at: string
  notes?: string
  record_type?: string  // 记录类型: 'purchase' | 'price'
}

interface ProductSuggestion {
  id: number
  name: string
  brand?: string
  ingredient_id?: number | null
  ingredient_name?: string
  matched_alias?: string
}

interface Merchant {
  id: number
  name: string
  default_currency?: string | null
  effective_currency?: string | null
}

const records = ref<PriceRecord[]>([])
const loading = ref(true)
const error = ref<string | null>(null)

const scannerOpen = ref(false)
const barcodeLookupLoading = ref(false)
const createProductDialog = ref(false)
const createProductData = ref({ barcode: '', name: '' })

async function handleScannedBarcode(code: string) {
  barcodeLookupLoading.value = true
  try {
    const result = await lookupBarcode(code)
    if (result.found && result.product.id) {
      const p = result.product
      selectedProduct.value = { id: p.id, name: p.name || '' } as ProductSuggestion
      productSearch.value = p.name || ''
      form.value.product_id = p.id
      return
    }
    if (result.found) {
      const brand = (result.product.brand || '').trim()
      const name = (result.product.name || '').trim()
      createProductData.value = {
        barcode: code,
        name: brand && name && !name.includes(brand) ? `${brand} ${name}` : name,
      }
      createProductDialog.value = true
    } else if (result.has_enabled_providers) {
      showSnackbar(result.errors[0] || t('prices.noBarcodeProductInfo'), 'info')
    } else {
      showSnackbar(t('products.noMatchingProductNoService'), 'info')
    }
  } finally {
    barcodeLookupLoading.value = false
  }
}

function goCreateProduct() {
  createProductDialog.value = false
  const prefill = {
    barcode: createProductData.value.barcode,
    name: createProductData.value.name,
  }
  sessionStorage.setItem('barcode-new-product', JSON.stringify(prefill))
  closeDialog()
  router.push({ path: '/data/products', query: { ...prefill, returnTo: '/prices' } })
}

// 手动搜索无结果时：带名称跳到新增商品页（与扫码未命中同一闭环），返回后自动选中
function goCreateProductByName() {
  const name = normalizeProductSearch(productSearch.value)
  if (!name) return
  const prefill = { barcode: '', name }
  sessionStorage.setItem('barcode-new-product', JSON.stringify(prefill))
  closeDialog()
  router.push({ path: '/data/products', query: { ...prefill, returnTo: '/prices' } })
}

const snackbar = ref({ show: false, message: '', color: 'error' })
function showSnackbar(message: string, color: string = 'error') {
  snackbar.value = { show: true, message, color }
}
const searchQuery = ref((route.query.search as string) || '')
const pageSize = ref(Number(route.query.pageSize) || 20)
const currentPage = ref(Number(route.query.page) || 1)
const total = ref(0)

// 筛选器相关
const categoryOptions = ref<{ value: number; title: string }[]>([])
const requestFilters = ref<Record<string, any>>({})

const priceFilters = computed<FilterConfig[]>(() => [
  {
    key: 'merchant_ids',
    label: t('prices.merchant'),
    type: 'select',
    items: merchantOptions.value.map(m => ({ value: m.id, title: (m as any).display_name || m.name })),
    minWidth: '180px',
    maxWidth: '240px',
  },
  {
    key: 'ingredient_category_ids',
    label: t('products.filterIngredientCategory'),
    type: 'select',
    items: categoryOptions.value,
    minWidth: '160px',
    maxWidth: '220px',
  },
  {
    key: 'record_types',
    label: t('prices.recordType'),
    type: 'select',
    items: [
      { value: 'purchase', title: t('prices.recordTypePurchase') },
      { value: 'price', title: t('prices.recordTypePrice') },
    ],
    minWidth: '140px',
    maxWidth: '180px',
  },
  {
    key: 'date_range',
    label: t('prices.dateFilter'),
    type: 'date-range',
    minWidth: '260px',
  },
])

const onFilterChange = (filterState: Record<string, any>) => {
  currentPage.value = 1
  requestFilters.value = filterState
  loadRecords()
}

const loadCategories = async () => {
  try {
    const response = await api.get('/ingredients/categories')
    categoryOptions.value = (response || []).map((c: any) => ({
      value: c.id,
      title: c.display_name || c.name,
    }))
  } catch (e: any) {
    console.error('Failed to load categories', e)
  }
}

// 对话框相关
const showDialog = ref(false)
const isEditing = ref(false)
const editingId = ref<number | null>(null)
const saving = ref(false)
const formRef = ref()
const formValid = ref(false)

// 表单数据
const form = ref({
  product_id: null as number | null,
  product_name: '',  // 用于显示商品名称
  price: null as number | null,
  original_quantity: null as number | null,
  original_unit: '',
  merchant_id: null as number | null,
  recorded_at: '',
  notes: '',
  is_purchase: true  // 是否为购买记录（默认为 true）
})

// 商品自动完成相关
const productSearch = ref('')
const productSuggestions = ref<ProductSuggestion[]>([])
const productLoading = ref(false)
const selectedProduct = ref<ProductSuggestion | null>(null)

// 选中商品后是否把单位下拉切到该商品（或其关联原料）的「默认单位」：
// 新增/扫码进入时为 true；编辑既有记录、再次记录时为 false（沿用记录里的单位）。
const applyEntityDefaultUnitOnSelect = ref(true)

function normalizeProductSearch(value: any): string {
  if (typeof value === 'string') return value
  if (value && typeof value === 'object' && typeof value.name === 'string') return value.name
  return ''
}

function onProductSearchUpdate(value: any) {
  const normalized = normalizeProductSearch(value)
  productSearch.value = normalized
  // 新增时「输入名称」可替代选择商品，名称变化即清旧校验错误（保存时会重新校验）
  if (!isEditing.value) formRef.value?.resetValidation()
}

// 获取当前时间的本地格式 (YYYY-MM-DDTHH:mm)
const getCurrentLocalDateTime = () => {
  const now = new Date()
  const year = now.getFullYear()
  const month = String(now.getMonth() + 1).padStart(2, '0')
  const day = String(now.getDate()).padStart(2, '0')
  const hours = String(now.getHours()).padStart(2, '0')
  const minutes = String(now.getMinutes()).padStart(2, '0')
  return `${year}-${month}-${day}T${hours}:${minutes}`
}

// 将 UTC ISO 时间字符串转换为 datetime-local 输入框所需的本地时间格式
const toDatetimeLocalValue = (isoStr: string) => {
  const d = new Date(isoStr)
  const pad = (n: number) => n.toString().padStart(2, '0')
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}`
}

// 商家选项
const merchantOptions = ref<Merchant[]>([])

// 币种选择（对齐 QuickPriceRecordDialog / PriceRecordForm）
const currencies = ref<any[]>([])
const recordCurrency = ref<string>('CNY')

const applyCurrency = (code: string) => {
  recordCurrency.value = code || 'CNY'
}

// 商家变化时联动币种（商家默认币种优先）
const onMerchantChange = (val: number | null) => {
  const m = merchantOptions.value.find((x) => x.id === val)
  applyCurrency(m?.default_currency || m?.effective_currency || 'CNY')
}

// 单位选项（从 API 动态加载）
const unitOptions = ref<UnitOption[]>([])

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

// 全局单位基准：实体自定义单位每次都从这份基准重建，
// 不能向已有 unitOptions 追加，否则切换商品会残留上一个商品的单位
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
const loadEntityUnits = async (productId: number | null, ingredientId?: number | null) => {
  const sequence = ++entityUnitsSequence
  const base = await ensureBaseUnits()
  const options = await loadEntityUnitOptions('product', productId, {
    baseOptions: base,
    ingredientId,
  })
  if (sequence !== entityUnitsSequence) return
  unitOptions.value = options
}

// 表单验证规则
// 新增时「选中商品」或「输入商品名称」其一即可（保存后按名称创建商品+同名原料）；
// 编辑态必须选中商品（换绑需要真实商品 id，不支持按名建）。
const productIdRules = [
  (v: ProductSuggestion | null) => {
    if (v) return true
    if (!isEditing.value && normalizeProductSearch(productSearch.value)) return true
    return t('prices.chooseOrInputProduct')
  }
]

const priceRules = [
  (v: number | null) => v !== null && v > 0 || t('prices.validPrice')
]

const quantityRules = [
  (v: number | null) => v !== null && v > 0 || t('prices.validQuantity')
]

const unitRules = [
  (v: string) => !!v || t('prices.chooseUnit')
]

// 会话记忆的键名
const SESSION_KEYS = {
  MERCHANT_ID: 'price_form_merchant_id',
  IS_PURCHASE: 'price_form_is_purchase'
} as const

const totalPages = computed(() => Math.ceil(total.value / pageSize.value))
const totalVisible = computed(() => lgAndUp.value ? 7 : md.value ? 5 : 3)

// 同步分页状态到 URL 查询参数
const syncToUrl = () => {
  router.replace({
    query: {
      ...route.query,
      page: String(currentPage.value),
      pageSize: String(pageSize.value),
      ...(searchQuery.value ? { search: searchQuery.value } : {}),
    }
  })
}

let searchTimeout: ReturnType<typeof setTimeout> | null = null
let productSearchTimeout: ReturnType<typeof setTimeout> | null = null

const debouncedSearch = () => {
  if (searchTimeout) clearTimeout(searchTimeout)
  searchTimeout = setTimeout(() => {
    currentPage.value = 1
    syncToUrl()
    loadRecords()
  }, 300)
}

// 处理商品选择，确保显示名称而不是ID
const onProductSelect = (productId: number | null) => {
  form.value.product_id = productId
  if (productId) {
    const selectedProduct = productSuggestions.value.find(p => p.id === productId)
    if (selectedProduct) {
      // 更新搜索值为商品名称，防止显示ID
      productSearch.value = selectedProduct.name
    }
  }
}

let loadRecordsSequence = 0
const loadRecords = async () => {
  const requestSequence = ++loadRecordsSequence
  loading.value = true
  error.value = null
  try {
    const skip = (currentPage.value - 1) * pageSize.value
    const params: Record<string, any> = { skip, limit: pageSize.value }
    if (searchQuery.value) params.search = searchQuery.value
    // 筛选参数
    if (requestFilters.value.merchant_ids?.length) {
      params.merchant_ids = requestFilters.value.merchant_ids.join(',')
    }
    if (requestFilters.value.ingredient_category_ids?.length) {
      params.ingredient_category_ids = requestFilters.value.ingredient_category_ids.join(',')
    }
    if (requestFilters.value.record_types?.length) {
      params.record_types = requestFilters.value.record_types.join(',')
    }
    if (requestFilters.value.date_range_start) {
      params.start_date = requestFilters.value.date_range_start
    }
    if (requestFilters.value.date_range_end) {
      params.end_date = requestFilters.value.date_range_end
    }
    const response = await api.get('/products', { params })
    if (requestSequence !== loadRecordsSequence) return
    records.value = response.items || []
    total.value = response.total || 0
  } catch (e: any) {
    if (requestSequence !== loadRecordsSequence) return
    error.value = getErrorMessage(e, t('prices.loadFailed'))
  } finally {
    if (requestSequence === loadRecordsSequence) loading.value = false
  }
}

const loadMerchants = async () => {
  try {
    merchantOptions.value = (await fetchAllMerchants()) as Merchant[]
  } catch (e: any) {
    console.error('Failed to load merchants', e)
  }
}

let searchProductsSequence = 0
const searchProducts = async () => {
  const requestSequence = ++searchProductsSequence
  if (!productSearch.value || productSearch.value.length < 1) {
    productSuggestions.value = []
    return
  }

  productLoading.value = true
  try {
    const response = await api.get('/products/autocomplete', {
      params: { q: productSearch.value, limit: 20 }
    })
    if (requestSequence !== searchProductsSequence) return
    productSuggestions.value = response || []
  } catch (e: any) {
    if (requestSequence !== searchProductsSequence) return
    console.error('Failed to search products', e)
    productSuggestions.value = []
  } finally {
    if (requestSequence === searchProductsSequence) productLoading.value = false
  }
}

const handlePageSizeChange = () => {
  currentPage.value = 1
  syncToUrl()
  loadRecords()
}

const onPageChange = (page: number) => {
  currentPage.value = page
  syncToUrl()
  loadRecords()
}

// 监听商品搜索输入，执行防抖搜索
watch(productSearch, (newSearch) => {
  if (productSearchTimeout) clearTimeout(productSearchTimeout)
  productSearchTimeout = setTimeout(() => {
    const query = normalizeProductSearch(newSearch)
    if (query) {
      searchProducts()
    } else {
      // 递增序号作废在途请求，防止旧响应把已清空的建议列表重新填上
      searchProductsSequence++
      productLoading.value = false
      productSuggestions.value = []
    }
  }, 300)
})

// 监听选中的商品对象，同步 product_id 到表单
watch(selectedProduct, async (newProduct, oldProduct) => {
  form.value.product_id = newProduct?.id || null
  // 商品选择后重建单位列表（商品自定义单位 + 关联原料回退 + 全局单位）
  const productId = newProduct?.id ?? null
  loadEntityUnits(productId, newProduct?.ingredient_id ?? null)

  // 只有「用户真正换了另一个商品」才套用该商品的默认单位：
  // 编辑既有记录 / 再次记录走预填分支（applyEntityDefaultUnitOnSelect=false），
  // 不清掉记录里原有的单位。
  const changed = productId !== (oldProduct?.id ?? null)
  if (!productId || !changed || !applyEntityDefaultUnitOnSelect.value) return
  const defaultUnit = await fetchEntityDefaultUnitName(
    'product', productId, newProduct?.ingredient_id ?? null,
  )
  // 期间可能又换商品 / 关掉对话框：仅当它仍是当前选中商品才落地
  if (defaultUnit && form.value.product_id === productId) {
    form.value.original_unit = defaultUnit
  }
  // 记价默认数量：规格 > 1 个记价偏好单位折算 > 1（仅新增时用户主动换商品的分支）
  const spec = await fetchProductSpec(productId)
  const unitIndex = await loadUnitInfoIndex()
  if (form.value.product_id !== productId) return
  form.value.original_quantity = defaultRecordQuantity({
    spec,
    currentUnit: form.value.original_unit,
    prefUnitName: priceUnitName.value,
    unitIndex,
  })
}, { immediate: true })

const formatPrice = (price: any) => (parseFloat(price) || 0).toFixed(2)


// 从会话存储加载记忆的值
const loadSessionMemory = () => {
  const savedMerchantId = sessionStorage.getItem(SESSION_KEYS.MERCHANT_ID)
  const savedIsPurchase = sessionStorage.getItem(SESSION_KEYS.IS_PURCHASE)

  return {
    merchantId: savedMerchantId ? parseInt(savedMerchantId, 10) : null,
    isPurchase: savedIsPurchase ? savedIsPurchase === 'true' : true  // 默认为 true
  }
}

// 保存到会话存储
const saveSessionMemory = () => {
  if (form.value.merchant_id !== null && form.value.merchant_id !== undefined) {
    sessionStorage.setItem(SESSION_KEYS.MERCHANT_ID, form.value.merchant_id.toString())
  }
  sessionStorage.setItem(SESSION_KEYS.IS_PURCHASE, String(form.value.is_purchase))
}

const openAddDialog = () => {
  isEditing.value = false
  editingId.value = null
  // 新增：选中商品后套用该商品的默认单位
  applyEntityDefaultUnitOnSelect.value = true

  // 加载会话记忆
  const sessionMemory = loadSessionMemory()

  form.value = {
    product_id: null,
    product_name: '',
    price: null,
    original_quantity: 1,  // 默认数量为 1
    original_unit: priceUnitName.value,   // 默认单位为斤
    merchant_id: sessionMemory.merchantId,
    recorded_at: getCurrentLocalDateTime(),  // 默认为当前时间
    notes: '',
    is_purchase: sessionMemory.isPurchase
  }
  productSearch.value = ''
  productSuggestions.value = []
  selectedProduct.value = null
  // 币种：会话记忆的商家默认币种优先，否则回退 CNY
  const memMerchant = merchantOptions.value.find((m) => m.id === sessionMemory.merchantId)
  void applyCurrency(memMerchant?.default_currency || memMerchant?.effective_currency || 'CNY')
  showDialog.value = true
}

const openRecordAgainDialog = (record: PriceRecord) => {
  isEditing.value = false
  editingId.value = null
  // 再次记录：沿用该记录原有的单位，不套用商品默认单位
  applyEntityDefaultUnitOnSelect.value = false
  form.value = {
    product_id: record.product_id,
    product_name: record.product_name,
    price: null,
    original_quantity: record.original_quantity,
    original_unit: record.original_unit,
    merchant_id: record.merchant_id || null,
    recorded_at: getCurrentLocalDateTime(),
    notes: '',
    is_purchase: (record as any).record_type !== 'price'
  }
  productSearch.value = record.product_name
  productSuggestions.value = [{ id: record.product_id, name: record.product_name }]
  selectedProduct.value = { id: record.product_id, name: record.product_name }
  void applyCurrency(record.currency || 'CNY')
  showDialog.value = true
}

const openEditDialog = (record: PriceRecord) => {
  isEditing.value = true
  editingId.value = record.id
  // 编辑既有记录：保留记录里的单位，不套用商品默认单位
  applyEntityDefaultUnitOnSelect.value = false
  form.value = {
    product_id: record.product_id,
    product_name: record.product_name,
    price: parseFloat(String(record.price)),
    original_quantity: record.original_quantity,
    original_unit: record.original_unit,
    merchant_id: record.merchant_id || null,
    recorded_at: record.recorded_at ? toDatetimeLocalValue(record.recorded_at) : '',
    notes: record.notes || '',
    is_purchase: (record as any).record_type !== 'price'  // record_type 为 'price' 时不是购买记录
  }
  productSearch.value = record.product_name
  productSuggestions.value = [{ id: record.product_id, name: record.product_name }]
  selectedProduct.value = { id: record.product_id, name: record.product_name }
  void applyCurrency(record.currency || 'CNY')
  showDialog.value = true
}

const closeDialog = () => {
  showDialog.value = false
  formRef.value?.reset()
  selectedProduct.value = null
  applyEntityDefaultUnitOnSelect.value = true
}

const consumeReturnedProduct = async () => {
  const raw = sessionStorage.getItem('barcode-price-return')
  if (!raw) return
  sessionStorage.removeItem('barcode-price-return')
  try {
    const product = JSON.parse(raw)
    if (!product?.id) return
    const productName = normalizeProductSearch(product.name || '')
    openAddDialog()
    await nextTick()
    selectedProduct.value = { id: product.id, name: productName } as ProductSuggestion
    productSuggestions.value = [{ id: product.id, name: productName }]
    productSearch.value = productName
    form.value.product_id = product.id
    form.value.product_name = productName
  } catch {
    // ignore malformed return data
  }
}

const saveRecord = async () => {
  // Vuetify 3 validate() 返回 Promise，需 await 后判 valid（旧写法恒 truthy 拦不住）
  const validation = await formRef.value?.validate()
  if (validation && !validation.valid) return

  saving.value = true
  try {
    const data: Record<string, any> = {
      price: form.value.price,
      original_quantity: form.value.original_quantity,
      original_unit: form.value.original_unit,
      merchant_id: form.value.merchant_id,
      currency: recordCurrency.value,
      notes: form.value.notes || null,
      record_type: form.value.is_purchase ? 'purchase' : 'price'  // 映射到后端的 record_type
    }

    // 如果有记录时间，添加到数据中
    if (form.value.recorded_at) {
      data.recorded_at = new Date(form.value.recorded_at).toISOString()
    }

    if (isEditing.value && editingId.value) {
      // 更新记录（校验规则保证商品必选；换绑商品由后端同步商品名快照并重算标准量）
      data.product_id = form.value.product_id
      await api.put(`/products/${editingId.value}`, data)
    } else {
      // 创建记录
      const productName = normalizeProductSearch(productSearch.value)
      if (form.value.product_id) {
        data.product_id = form.value.product_id
      } else if (productName) {
        data.product_name = productName
      }
      await api.post('/products', data)
    }

    // 保存会话记忆（仅在新增记录时）
    if (!isEditing.value) {
      saveSessionMemory()
    }

    closeDialog()
    loadRecords()
  } catch (e: any) {
    console.error('Failed to save record', e)
    showSnackbar(getErrorMessage(e, t('prices.saveFailed')), 'error')
  } finally {
    saving.value = false
  }
}

const deleteRecord = async (id: number) => {
  if (!(await ask({ text: t('prices.deleteConfirm'), color: 'error', confirmText: t('prices.delete') }))) return
  try {
    await api.delete(`/products/${id}`)
    loadRecords()
  } catch (e: any) {
    console.error('Failed to delete', e)
    showSnackbar(getErrorMessage(e, t('prices.deleteFailed')), 'error')
  }
}

// 监听全局刷新事件
const handleRefresh = () => {
  loadRecords()
}

onMounted(() => {
  loadRecords()
  loadMerchants()
  loadCategories()
  loadUnits()
  loadCurrencies().then((list) => { currencies.value = list }).catch(() => {})
  consumeReturnedProduct()
  window.addEventListener('app-refresh', handleRefresh)
})

onUnmounted(() => {
  window.removeEventListener('app-refresh', handleRefresh)
})
</script>
