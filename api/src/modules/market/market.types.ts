export interface PersonalMarketFood {
  name: string;
  category: string;
  unit: string;
  quantity: number;
}

export interface MarketItem {
  id: string;
  name: string;
  quantity: number;
  unit: string;
  category: string;
  note: string;
  assigneeId: string | null;
  cost: number | null;
  purchasedAt: string | null;
  plannedQuantity?: number;
  unitPrice?: number | null;
  store?: string;
}

export interface MarketList {
  id: string;
  name: string;
  date: string;
  note: string;
  items: MarketItem[];
  budget?: number | null;
}

export interface PantryItem {
  id: string;
  name: string;
  quantity: number;
  unit: string;
  category: string;
  location: 'chilled' | 'frozen' | 'shelf';
  storedOn: string;
  expiresOn: string;
  reminderDays?: number | null;
  sourcePurchaseId?: string;
}

export interface Ingredient {
  name: string;
  quantity: number;
  unit: string;
}

export interface MarketRecipe {
  id: string;
  creatorId: string;
  name: string;
  minutes: number;
  servings: number;
  ingredients: Ingredient[];
  instructions: string;
  imageUrl: string;
  imageId?: string;
  savedBy: string[];
}

export interface MarketMeal {
  id: string;
  date: string;
  slot: 'breakfast' | 'lunch' | 'dinner';
  recipeId: string;
  servings?: number;
}

export interface MarketNotice {
  id: string;
  kind: 'assignment' | 'activity' | 'expiry' | 'meal';
  title: string;
  detail: string;
  date: string;
  recipientId?: string;
}

export interface Usage {
  name?: string;
  reason?: string;
  category: string;
  quantity: number;
  unit: string;
  kind: 'used' | 'waste';
  date: string;
}

export interface Purchase {
  itemId: string;
  category: string;
  cost: number | null;
  date: string;
  listId?: string;
  listName?: string;
  name?: string;
  unit?: string;
  quantity?: number;
  unitPrice?: number | null;
  store?: string;
}

export interface MarketData {
  lists: MarketList[];
  fridge: PantryItem[];
  recipes: MarketRecipe[];
  meals: MarketMeal[];
  events: MarketNotice[];
  usage: Usage[];
  purchases: Purchase[];
  description: string;
  importedPurchases: string[];
  listHistory: {
    listId: string;
    title: string;
    detail: string;
    date: string;
  }[];
  completedOperations: string[];
}

export interface MarketPreferences {
  expiry: boolean;
  assignment: boolean;
  meal: boolean;
  activity: boolean;
  reminderDays: number;
}

export interface MarketMember {
  id: string;
  name: string;
}

export const defaultPreferences: MarketPreferences = {
  expiry: true,
  assignment: true,
  meal: false,
  activity: false,
  reminderDays: 3,
};

export function marketData(saved?: Partial<MarketData>): MarketData {
  return {
    lists: saved?.lists ?? [],
    fridge: saved?.fridge ?? [],
    recipes: saved?.recipes ?? [],
    meals: saved?.meals ?? [],
    events: saved?.events ?? [],
    usage: saved?.usage ?? [],
    purchases: saved?.purchases ?? [],
    description: saved?.description ?? '',
    importedPurchases: saved?.importedPurchases ?? [],
    listHistory: saved?.listHistory ?? [],
    completedOperations: saved?.completedOperations ?? [],
  };
}
