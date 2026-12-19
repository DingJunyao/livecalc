<template>
  <!-- 顶部导航栏 - 移到 container 外面以便固定 -->
  <v-app-bar elevation="0" color="background" density="comfortable" fixed>
    <v-app-bar-nav-icon @click="toggleSidebar(isDesktop)" />
    <v-app-bar-title class="text-h6">{{ t('ingredients.title') }}</v-app-bar-title>
    <template #append>
      <CalcContextMenu />
      <v-btn icon="mdi-refresh" variant="text" :loading="loading" @click="loadIngredients" />
    </template>
  </v-app-bar>

  <v-container fluid class="list-grid-container">
    <div class="d-flex ga-2 mb-4 align-center">
      <v-text-field
        v-model="search"
        :label="t('ingredients.search')"
        prepend-inner-icon="mdi-magnify"
        variant="outlined"
        density="compact"
        hide-details
        clearable
        class="flex-grow-1"
        @update:model-value="debouncedSearch"
      />
      <FilterBar
        :filters="ingredientFilters"
        :mobile="mdAndDown"
        @change="onFilterChange"
      />
    </div>

    <!-- 加载中 -->
    <div v-if="loading" class="text-center py-8">
      <v-progress-circular indeterminate color="primary" size="64" />
      <div class="text-body-1 mt-4">{{ t('ingredients.loading') }}</div>
    </div>

    <!-- 错误提示 -->
    <v-alert v-else-if="error" type="error" class="mb-4">
      {{ error }}
      <template #append>
        <v-btn variant="text" @click="loadIngredients">{{ t('ingredients.retry') }}</v-btn>
      </template>
    </v-alert>

    <!-- 原料列表 -->
    <template v-else>
      <!-- 移动端：列表样式 -->
      <v-card v-if="smAndDown" elevation="0">
        <v-list lines="two">
          <v-list-item
            v-for="item in items"
            :key="item.id"
            :to="`/data/ingredients/${item.id}`"
          >
            <template #prepend>
              <v-avatar color="secondary" size="40">
                <span class="text-white font-weight-bold">{{ item.name?.charAt(0) }}</span>
              </v-avatar>
            </template>

            <v-list-item-title>
              {{ pendingName(item) }}
              <v-chip v-if="hasPending('ingredient', item.id)" size="x-small" color="info" variant="tonal" class="ms-1">{{ t('ingredients.pendingEdit') }}</v-chip>
            </v-list-item-title>
            <v-list-item-subtitle>
              <span>{{ pendingCategory(item) }}</span>
              <span v-if="item.latest_price != null" class="text-tertiary font-weight-bold ms-2">
                {{ formatMoney(item.latest_price, userCurrency) }}<span v-if="item.latest_price_unit" class="text-caption font-weight-regular text-medium-emphasis"> / {{ item.latest_price_unit }}</span>
              </span>
            </v-list-item-subtitle>

            <template #append>
              <div
                v-if="item.sparkline_data"
                style="width: 64px; height: 36px; position: relative; flex-shrink: 0; margin-inline-end: 4px"
              >
                <SparklineBackground :data="item.sparkline_data" color="secondary" height="36" />
              </div>
              <FavoriteButton
                :active="favoriteIds.has(item.id)"
                @toggle="onToggleFavorite(item.id)"
              />
              <v-btn
                icon="mdi-tag-plus"
                size="small"
                variant="text"
                :loading="loadingProductsFor === item.id"
                @click.prevent="openPriceDialog(item)"
              />
              <v-btn :icon="localeStore.isRtl ? 'mdi-chevron-left' : 'mdi-chevron-right'" size="small" variant="text" />
            </template>
          </v-list-item>

          <v-list-item v-if="items.length === 0">
            <v-list-item-title class="text-center text-medium-emphasis">
              {{ t('ingredients.empty') }}
            </v-list-item-title>
          </v-list-item>
        </v-list>
      </v-card>

      <!-- 桌面端：卡片网格 -->
      <v-row v-else>
        <v-col
          v-for="item in items"
          :key="item.id"
          cols="12"
          sm="6"
          md="4"
          lg="3"
          xl="2"
        >
          <v-card
            elevation="0"
            class="list-grid-card"
            :to="`/data/ingredients/${item.id}`"
            hover
          >
            <SparklineBackground
              v-if="item.sparkline_data"
              :data="item.sparkline_data"
              color="secondary"
            />
            <v-card-text style="position: relative; z-index: 1">
              <div class="d-flex align-center mb-2">
                <v-avatar color="secondary" size="40" class="me-3">
                  <span class="text-white font-weight-bold">{{ item.name?.charAt(0) }}</span>
                </v-avatar>
                <div class="text-body-2 font-weight-medium text-truncate">
                  {{ pendingName(item) }}
                  <v-chip v-if="hasPending('ingredient', item.id)" size="x-small" color="info" variant="tonal" class="ms-1">{{ t('ingredients.pendingEdit') }}</v-chip>
                </div>
              </div>
              <v-chip size="x-small" color="default" variant="outlined">
                {{ pendingCategory(item) }}
              </v-chip>
              <div v-if="item.latest_price != null" class="text-subtitle-1 font-weight-bold text-tertiary mb-1">
                {{ formatMoney(item.latest_price, userCurrency) }}<span v-if="item.latest_price_unit" class="text-caption font-weight-regular text-medium-emphasis"> / {{ item.latest_price_unit }}</span>
              </div>
            </v-card-text>
            <v-divider />
            <v-card-actions style="position: relative; z-index: 1">
              <v-spacer />
              <FavoriteButton
                :active="favoriteIds.has(item.id)"
                @toggle="onToggleFavorite(item.id)"
              />
              <v-btn
                icon="mdi-tag-plus"
                size="small"
                variant="text"
                :loading="loadingProductsFor === item.id"
                @click.prevent="openPriceDialog(item)"
              />
            </v-card-actions>
          </v-card>
        </v-col>

        <v-col v-if="items.length === 0" cols="12">
          <div class="text-center py-8 text-medium-emphasis">{{ t('ingredients.empty') }}</div>
        </v-col>
      </v-row>
    </template>

    <!-- 分页器 -->
    <div v-if="total > 0" class="d-flex flex-wrap justify-center align-center ga-2 pa-4">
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
          :label="t('ingredients.perPage')"
          variant="outlined"
          density="compact"
          hide-details
          style="max-width: 90px"
          @update:model-value="handlePageSizeChange"
        />
        <span class="text-caption text-medium-emphasis">{{ t('ingredients.totalCount', { count: total }) }}</span>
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
      @click="showAddDialog = true"
    />

    <!-- 快速记录价格对话框 -->
    <QuickPriceRecordDialog
      v-model="showPriceDialog"
      :product-id="priceDialogProduct?.id ?? null"
      :product-name="priceDialogProduct?.name ?? ''"
      :products="priceDialogProducts"
      @saved="onPriceSaved"
    />

    <!-- 提示消息 -->
    <v-snackbar v-model="showSnackbar" :color="snackbarColor" :timeout="3000">
      {{ snackbarText }}
    </v-snackbar>

    <!-- 添加对话框 -->
    <v-dialog v-model="showAddDialog" max-width="500">
      <v-card>
        <v-card-title class="d-flex align-center pa-4">
          <span class="text-h6">{{ t('ingredients.addTitle') }}</span>
          <v-spacer />
          <v-btn icon="mdi-close" variant="text" size="small" :aria-label="t('common.close')" @click="showAddDialog = false" />
        </v-card-title>
        <v-card-text>
          <v-form>
            <v-text-field
              v-model="form.name"
              :label="t('ingredients.ingredientName')"
              variant="outlined"
              required
              class="mb-4"
            />
            <v-combobox
              v-model="form.aliases"
              :label="t('ingredients.aliases')"
              variant="outlined"
              class="mb-4"
              chips
              multiple
              closable-chips
              hide-selected
              :placeholder="t('ingredients.aliasesPlaceholder')"
              :no-data-text="t('ingredients.aliasesNoData')"
              :delimiters="[',', '，', ' ']"
            />
            <v-select
              v-model="form.category_id"
              :items="categories"
              :item-title="(item: any) => item.display_name || item.name"
              item-value="id"
              :label="t('ingredients.category')"
              variant="outlined"
              class="mb-4"
              clearable
              :placeholder="t('ingredients.categoryPlaceholder')"
            />
            <!-- 自定义单位 / 营养信息：在新增原料时先填好，保存原料时一并保存 -->
            <div class="d-flex flex-wrap ga-2 mt-4">
              <v-btn
                variant="tonal"
                color="primary"
                prepend-icon="mdi-ruler"
                @click="showDraftUnitsDialog = true"
              >
                {{ draftUnits.length > 0
                  ? t('products.draftUnitsButtonCount', { count: draftUnits.length })
                  : t('products.draftUnitsButton') }}
              </v-btn>
              <v-btn
                variant="tonal"
                color="success"
                prepend-icon="mdi-food-apple-outline"
                @click="showDraftNutritionDialog = true"
              >
                {{ draftNutrientCount > 0
                  ? t('products.draftNutritionButtonCount', { count: draftNutrientCount })
                  : t('products.draftNutritionButton') }}
              </v-btn>
            </div>
            <div class="text-caption text-medium-emphasis mt-2">
              {{ t('products.draftSavedTogether', { target: t('common.entityIngredient') }) }}
            </div>
          </v-form>
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn @click="showAddDialog = false">{{ t('prices.cancel') }}</v-btn>
          <v-btn color="primary" :loading="saving" @click="saveItem">{{ t('prices.save') }}</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <!-- 新增原料时的自定义单位 / 营养信息草稿编辑（保存原料时才落库） -->
    <EntityDraftUnitsDialog
      v-model="showDraftUnitsDialog"
      v-model:units="draftUnits"
      :target="t('common.entityIngredient')"
    />
    <EntityDraftNutritionDialog
      v-model="showDraftNutritionDialog"
      v-model:nutrients="draftNutrients"
      v-model:amount="draftNutritionBasis.amount"
      v-model:unit="draftNutritionBasis.unit"
      :target="t('common.entityIngredient')"
      @scan="applyDraftNutritionScan"
    />
  </v-container>
</template>

<script setup lang="ts">
import { ref, computed, onMounted, onUnmounted } from 'vue'
import { useI18n } from 'vue-i18n'
import CalcContextMenu from '@/components/layout/CalcContextMenu.vue'
import { useRoute, useRouter } from 'vue-router'
import { useDisplay } from 'vuetify'
import { api } from '@/api'
import { getErrorMessage } from '@/utils/errorHandler'
import { useMobileDrawerControl } from '@/composables/useMobileDrawer'
import QuickPriceRecordDialog from '@/components/prices/QuickPriceRecordDialog.vue'
import FilterBar from '@/components/common/FilterBar.vue'
import type { FilterConfig } from '@/components/common/FilterBar.vue'
import { useLatestPrices, formatUnitPrice } from '@/composables/useLatestPrices'
import { useUserCurrency } from '@/composables/useUserCurrency'
import { useLocaleStore } from '@/stores/locale'
import { formatMoney } from '@/utils/currency'
import SparklineBackground from '@/components/charts/SparklineBackground.vue'
import { useGlobalSnackbar } from '@/composables/useGlobalSnackbar'
import { useFavorites } from '@/composables/useFavorites'
import FavoriteButton from '@/components/common/FavoriteButton.vue'
import { usePendingProposals } from '@/composables/usePendingProposals'
import EntityDraftUnitsDialog from '@/components/entities/EntityDraftUnitsDialog.vue'
import EntityDraftNutritionDialog from '@/components/entities/EntityDraftNutritionDialog.vue'
import type { NutritionLabelScanResult } from '@/utils/nutritionLabelScan'
import { buildDraftNotices, persistEntityDrafts } from '@/utils/entityDrafts'
import type { EntityDraftNutrient, EntityDraftUnit } from '@/utils/entityDraftPlan'
import { DEFAULT_NUTRITION_BASIS } from '@/utils/nutritionBasis'

const { t } = useI18n()
const localeStore = useLocaleStore()
const route = useRoute()
const { currency: userCurrency } = useUserCurrency()
const router = useRouter()
const { isDesktop, toggleSidebar } = useMobileDrawerControl()
const { smAndDown, mdAndDown, md, lgAndUp } = useDisplay()

interface Ingredient {
  id: number
  name: string
  category?: string
  default_unit?: string
  created_at?: string
}

interface Category {
  id: number
  name: string
  display_name: string
  description?: string
}

const items = ref<Ingredient[]>([])

// 待审提议标记（普通用户：当前用户对该原料有 pending 提议时列表项显示"修改待审"）
const { load: loadPendingProposals, has: hasPending, getPayload: getPendingPayload } = usePendingProposals()

// 待审草稿覆盖：普通用户提交后，列表显示提议中的新值（name/category）
const pendingName = (item: Ingredient) => {
  const p = getPendingPayload('ingredient', item.id)
  return p?.name ?? item.name
}
const pendingCategory = (item: Ingredient) => {
  const p = getPendingPayload('ingredient', item.id)
  if (p?.category_id !== undefined) {
    const cat = categories.value.find(c => c.id === p.category_id)
    return cat?.display_name || cat?.name || t('ingredients.noCategory')
  }
  return item.category || t('ingredients.noCategory')
}

// 当天平均单价
const { load: loadLatestPrices } = useLatestPrices(
  items,
  (item) => `/nutrition/ingredients/${item.id}/latest-price`
)
const loading = ref(true)
const error = ref<string | null>(null)
const search = ref((route.query.search as string) || '')
const showAddDialog = ref(false)
const saving = ref(false)

// 快速记录价格相关
const showPriceDialog = ref(false)
const priceDialogProduct = ref<{ id: number; name: string } | null>(null)
const priceDialogProducts = ref<{ id: number; name: string }[]>([])
const loadingProductsFor = ref<number | null>(null)

// 提示消息
const showSnackbar = ref(false)
const snackbarText = ref('')
const snackbarColor = ref('info')

// 分类列表
const categories = ref<Category[]>([])

const form = ref({
  name: '',
  category_id: null as number | null,
  aliases: [] as string[],
})

// 新增原料时的「自定义单位 / 营养信息」草稿：原料创建成功后才落库（原料层级）
const showDraftUnitsDialog = ref(false)
const showDraftNutritionDialog = ref(false)
const draftUnits = ref<EntityDraftUnit[]>([])
const draftNutrients = ref<EntityDraftNutrient[]>([])
// 草稿营养的基准（「每 X 单位」）：与营养素一起落库
const draftNutritionBasis = ref({ ...DEFAULT_NUTRITION_BASIS })
const draftNutrientCount = computed(() =>
  draftNutrients.value.filter(entry => entry.name.trim() && entry.value != null && Number(entry.value) > 0).length,
)

function resetDrafts() {
  showDraftUnitsDialog.value = false
  showDraftNutritionDialog.value = false
  draftUnits.value = []
  draftNutrients.value = []
  draftNutritionBasis.value = { ...DEFAULT_NUTRITION_BASIS }
}

/** 拍照识别带回的包装名称：名称栏还空着时预填（用户可改）。 */
function applyDraftNutritionScan(result: NutritionLabelScanResult) {
  if (!form.value.name.trim() && result.product_name) form.value.name = result.product_name
}

/** 本页只有一个 snackbar：有失败/跳过时优先展示它，否则展示保存结果。 */
function notifyDraftNotices(notices: { text: string; color: string }[]) {
  if (notices.length === 0) return
  const notice = notices.find(item => item.color === 'error' || item.color === 'warning')
    ?? notices[notices.length - 1]
  snackbarText.value = notice.text
  snackbarColor.value = notice.color
  showSnackbar.value = true
}

// 分页相关（从 URL 查询参数初始化）
const currentPage = ref(Number(route.query.page) || 1)
const pageSize = ref(Number(route.query.pageSize) || 20)
const total = ref(0)

const totalPages = computed(() => Math.ceil(total.value / pageSize.value))
const totalVisible = computed(() => lgAndUp.value ? 7 : md.value ? 5 : 3)

// 同步分页状态到 URL 查询参数
const syncToUrl = () => {
  router.replace({
    query: {
      ...route.query,
      page: String(currentPage.value),
      pageSize: String(pageSize.value),
      ...(search.value ? { search: search.value } : {}),
    }
  })
}

// 筛选器相关
const categoryOptions = ref<{ value: number; title: string }[]>([])
const requestFilters = ref<Record<string, any>>({})

const ingredientFilters = computed<FilterConfig[]>(() => [
  {
    key: 'category_ids',
    label: t('ingredients.filterCategory'),
    type: 'select',
    items: categoryOptions.value,
    minWidth: '160px',
    maxWidth: '240px',
  },
  {
    key: 'favorites_only',
    label: t('favorites.onlyFavorites'),
    type: 'toggle',
    minWidth: '140px',
  },
  {
    key: 'special_conditions',
    label: t('ingredients.filterSpecialConditions'),
    type: 'multicheck',
    items: [
      { value: 'no_nutrition', title: t('ingredients.noNutrition') },
      { value: 'no_price', title: t('ingredients.noPrice') },
      { value: 'no_recent_price', title: t('ingredients.noRecentPrice') },
      { value: 'single_price', title: t('ingredients.singlePrice') },
      { value: 'single_merchant', title: t('ingredients.singleMerchant') },
      { value: 'no_recipe', title: t('ingredients.noRecipe') },
      { value: 'no_product', title: t('ingredients.noProduct') },
    ],
    minWidth: '180px',
  },
])

const { notify } = useGlobalSnackbar()
const { ids: favoriteIds, load: loadFavorites, toggle: toggleFavoriteRaw } = useFavorites('ingredient')
const favoritesOnly = computed(() => requestFilters.value.favorites_only === true)

const onToggleFavorite = async (id: number) => {
  const wasFav = favoriteIds.value.has(id)
  try {
    await toggleFavoriteRaw(id)
    notify(wasFav ? t('favorites.unfavorited') : t('favorites.favorited'), wasFav ? 'info' : 'success')
    if (favoritesOnly.value) loadIngredients()
  } catch (e: any) {
    notify(getErrorMessage(e, wasFav ? t('favorites.unfavoriteFailed') : t('favorites.favoriteFailed')), 'error')
  }
}

const onFilterChange = (filterState: Record<string, any>) => {
  currentPage.value = 1
  requestFilters.value = filterState
  loadIngredients()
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

let searchTimeout: ReturnType<typeof setTimeout> | null = null

const debouncedSearch = () => {
  if (searchTimeout) clearTimeout(searchTimeout)
  searchTimeout = setTimeout(() => {
    currentPage.value = 1
    syncToUrl()
    loadIngredients()
  }, 300)
}

interface ProductItem {
  id: number
  name: string
}

const openPriceDialog = async (ingredient: Ingredient) => {
  loadingProductsFor.value = ingredient.id
  try {
    const response = await api.get('/products/entity', {
      params: { ingredient_id: ingredient.id, limit: 50 }
    })
    const products: ProductItem[] = response.items || []

    if (products.length === 0) {
      snackbarText.value = t('ingredients.noLinkedProducts')
      snackbarColor.value = 'warning'
      showSnackbar.value = true
      return
    }

    // 优先匹配同名商品，否则取第一个
    const matched = products.find(p => p.name === ingredient.name) || products[0]
    priceDialogProduct.value = matched
    priceDialogProducts.value = products
    showPriceDialog.value = true
  } catch (e: any) {
    console.error('Failed to load products', e)
    snackbarText.value = t('ingredients.loadProductsFailed')
    snackbarColor.value = 'error'
    showSnackbar.value = true
  } finally {
    loadingProductsFor.value = null
  }
}

let ingredientSparklineSequence = 0
const loadIngredientSparklines = async () => {
  const requestSequence = ++ingredientSparklineSequence
  const ids = items.value.map((i: Ingredient) => i.id).join(',')
  if (!ids) return
  try {
    const sparklines = await api.get('/sparklines/ingredients', { params: { ids } })
    if (requestSequence !== ingredientSparklineSequence) return
    if (sparklines) {
      items.value = items.value.map((item: any) => ({
        ...item,
        sparkline_data: sparklines[String(item.id)] || undefined
      }))
    }
  } catch (e) {
    console.error('Failed to load ingredient sparkline', e)
  }
}

const onPriceSaved = () => {
  // 价格记录保存成功后无需刷新原料列表
}

// 加载选项数据（分类和单位）
const loadOptions = async () => {
  try {
    const categoriesRes = await api.get('/ingredients/categories')
    categories.value = categoriesRes || []
  } catch (e: any) {
    console.error('Failed to load categories', e)
  }
}

let loadIngredientsSequence = 0
const loadIngredients = async () => {
  const requestSequence = ++loadIngredientsSequence
  loading.value = true
  error.value = null
  try {
    const skip = (currentPage.value - 1) * pageSize.value
    const params: Record<string, any> = {
      skip,
      limit: pageSize.value,
      sort_by: 'price_records'  // 按价格记录次数排序
    }
    if (search.value) {
      params.q = search.value
    }
    // 筛选参数
    if (requestFilters.value.category_ids?.length) {
      params.category_ids = requestFilters.value.category_ids.join(',')
    }
    // 特殊条件参数
    if (requestFilters.value.special_conditions?.length) {
      for (const cond of requestFilters.value.special_conditions) {
        params[cond] = 'true'
      }
    }
    // 收藏参数（主列表页默认置顶收藏）
    params.favorites_first = 'true'
    if (requestFilters.value.favorites_only === true) {
      params.favorites_only = 'true'
    }

    const response = await api.get('/ingredients', { params })
    if (requestSequence !== loadIngredientsSequence) return
    items.value = response.items || []
    total.value = response.total || 0
    // 基本数据到位，立即渲染页面
    loading.value = false
    // 后台加载价格和迷你图，互不影响
    loadLatestPrices()
    if (items.value.length > 0) loadIngredientSparklines()
  } catch (e: any) {
    if (requestSequence !== loadIngredientsSequence) return
    console.error('Failed to load ingredient', e)
    error.value = getErrorMessage(e, t('ingredients.loadFailed'))
    loading.value = false
  }
}

const handlePageSizeChange = () => {
  currentPage.value = 1
  syncToUrl()
  loadIngredients()
}

const onPageChange = (page: number) => {
  currentPage.value = page
  syncToUrl()
  loadIngredients()
}

const saveItem = async () => {
  if (!form.value.name.trim()) return

  saving.value = true
  try {
    const payload: any = {
      name: form.value.name,
    }

    // 只添加有值的字段
    if (form.value.category_id) {
      payload.category_id = form.value.category_id
    }
    if (form.value.aliases && form.value.aliases.length > 0) {
      payload.aliases = form.value.aliases
    }

    const response = await api.post('/ingredients', payload)
    // 原料已创建（拿到 id）→ 把自定义单位 / 营养信息草稿一并写**原料层级**
    const draftResult = await persistEntityDrafts('ingredient', response.id, draftUnits.value, draftNutrients.value, draftNutritionBasis.value)
    items.value.unshift(response)
    total.value++
    showAddDialog.value = false
    form.value = {
      name: '',
      category_id: null,
      aliases: [],
    }
    resetDrafts()
    notifyDraftNotices(buildDraftNotices(t, draftResult, t('common.entityIngredient')))
  } catch (e: any) {
    console.error('Failed to save ingredient', e)
  } finally {
    saving.value = false
  }
}

onMounted(() => {
  loadIngredients()
  loadOptions()
  loadCategories()
  loadPendingProposals()
  loadFavorites()
  window.addEventListener('app-refresh', loadIngredients)
})

onUnmounted(() => {
  window.removeEventListener('app-refresh', loadIngredients)
})
</script>
