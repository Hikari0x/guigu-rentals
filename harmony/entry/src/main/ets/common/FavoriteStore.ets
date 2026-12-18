import { FavoriteApi } from '../services/FavoriteApi';
import { Session } from './Session';

export class FavoriteStore {
  private static ids: Set<string> = new Set<string>();
  private static loaded: boolean = false;

  static clear(): void {
    FavoriteStore.ids.clear();
    FavoriteStore.loaded = false;
  }

  static isFavorited(houseId: string): boolean {
    return FavoriteStore.ids.has(houseId);
  }

  static isLoaded(): boolean {
    return FavoriteStore.loaded;
  }

  static async ensureLoaded(): Promise<void> {
    if (!Session.isLoggedIn()) {
      FavoriteStore.clear();
      return;
    }
    if (FavoriteStore.loaded) {
      return;
    }
    const ids = await FavoriteApi.ids();
    FavoriteStore.ids.clear();
    ids.forEach((id: string) => {
      FavoriteStore.ids.add(id);
    });
    FavoriteStore.loaded = true;
  }

  static reload(): void {
    FavoriteStore.clear();
    FavoriteStore.ensureLoaded().catch((e: Error) => {
    });
  }

  static mark(houseId: string, favorited: boolean): void {
    if (favorited) {
      FavoriteStore.ids.add(houseId);
    } else {
      FavoriteStore.ids.delete(houseId);
    }
  }

  static markRemoved(houseId: string): void {
    FavoriteStore.ids.delete(houseId);
  }
}
