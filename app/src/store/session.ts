import AsyncStorage from '@react-native-async-storage/async-storage';
import { create } from 'zustand';
import { createJSONStorage, persist } from 'zustand/middleware';
import { Platform } from 'react-native';
import type { SessionUser } from '@mirador/shared';
import { servedByServerOrigin } from '@/utils/web';
import { useRoundDrafts } from './round-drafts';

interface SessionState {
  /** Dirección del servidor del local (RF-01, RF-02). */
  serverUrl: string | null;
  user: SessionUser | null;
  hydrated: boolean;
  setServerUrl: (url: string | null) => void;
  signIn: (user: SessionUser) => void;
  signOut: () => void;
}

export const useSession = create<SessionState>()(
  persist(
    (set) => ({
      // En el PC (web servida por el servidor del local) no hace falta pasar por /setup.
      serverUrl: Platform.OS === 'web' ? servedByServerOrigin() : null,
      user: null,
      hydrated: false,
      setServerUrl: (serverUrl) => {
        if (serverUrl) useRoundDrafts.getState().bindServer(serverUrl);
        set({ serverUrl, user: null });
      },
      signIn: (user) => set({ user }),
      signOut: () => set({ user: null }),
    }),
    {
      name: 'mirador-sesion',
      storage: createJSONStorage(() => AsyncStorage),
      partialize: ({ serverUrl, user }) => ({ serverUrl, user }),
      // Un `serverUrl: null` guardado (p. ej. tras «Cambiar servidor») no debe dejar la web del PC
      // atascada en /setup: si la sirve el propio servidor, se vuelve a usar su dirección.
      merge: (persisted, current) => {
        const saved = (persisted ?? {}) as Partial<SessionState>;
        return { ...current, ...saved, serverUrl: saved.serverUrl ?? current.serverUrl };
      },
      onRehydrateStorage: () => () => useSession.setState({ hydrated: true }),
    },
  ),
);
