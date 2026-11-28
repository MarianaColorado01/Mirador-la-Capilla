import MaterialCommunityIcons from '@expo/vector-icons/MaterialCommunityIcons';
import { useEffect, useRef, useState } from 'react';
import { ActivityIndicator, Linking, StyleSheet, Text, View } from 'react-native';
import { WebView } from 'react-native-webview';
import { colors, space, type } from '@/theme';
import { AppButton } from './AppButton';
import { LEAFLET_HTML as HTML, TIMEOUT_MS, type LeafletMapProps } from './leaflet-page';

export { MARKER, type MapFocus, type MapPlace } from './leaflet-page';


type Props = LeafletMapProps;

/**
 * RF-61: mapa OpenStreetMap + Leaflet en una WebView. Mover el marcador del celular o centrar
 * no recarga la página. Si Leaflet o las teselas no cargan, muestra el fallo con Reintentar y
 * el resto de la pantalla sigue funcionando (RF-65).
 */
export function LeafletMap({ places, device, focus }: Props) {
  const web = useRef<WebView>(null);
  const [attempt, setAttempt] = useState(0);
  const [state, setState] = useState<'loading' | 'ready' | 'ok' | 'error'>('loading');
  const live = state === 'ready' || state === 'ok';
  const settled = state === 'ok' || state === 'error';

  useEffect(() => {
    if (settled) return;
    const t = setTimeout(() => setState('error'), TIMEOUT_MS);
    return () => clearTimeout(t);
  }, [settled, attempt]);

  useEffect(() => {
    if (live) web.current?.injectJavaScript(`setPlaces(${JSON.stringify(places)});true;`);
  }, [live, places]);
  useEffect(() => {
    if (live) web.current?.injectJavaScript(`setDevice(${JSON.stringify(device)});true;`);
  }, [live, device]);
  useEffect(() => {
    if (live && focus) web.current?.injectJavaScript(`focusOn(${JSON.stringify(focus)});true;`);
  }, [live, focus]);

  const retry = () => {
    setState('loading');
    setAttempt((a) => a + 1);
  };

  if (state === 'error') {
    return (
      <View style={[styles.box, styles.center]} accessibilityLiveRegion="polite">
        <MaterialCommunityIcons name="map-marker-off-outline" size={30} color={colors.red} />
        <Text style={type.h}>No se pudo cargar el mapa</Text>
        <Text style={[type.small, styles.text]}>El mapa necesita internet. La lista de lugares de abajo sigue disponible.</Text>
        <AppButton label="Reintentar" icon="refresh" variant="outline" compact onPress={retry} />
      </View>
    );
  }

  return (
    <View style={styles.box} accessible accessibilityLabel="Mapa del bar, los proveedores y tu posición. La lista de lugares está debajo.">
      <WebView
        key={attempt}
        ref={web}
        originWhitelist={['*']}
        source={{ html: HTML }}
        applicationNameForUserAgent="MiradorLaCapilla/1.0"
        nestedScrollEnabled
        onMessage={(e) => {
          const m = e.nativeEvent.data;
          if (m === 'ready') setState((s) => (s === 'loading' ? 'ready' : s));
          else if (m === 'tiles') setState('ok');
          else if (m === 'error') setState('error');
        }}
        onError={() => setState('error')}
        // Enlaces del mapa (la atribución de OSM) se abren en el navegador, no dentro del mapa.
        onShouldStartLoadWithRequest={(r) => {
          if (!r.url.startsWith('http')) return true;
          Linking.openURL(r.url);
          return false;
        }}
        style={styles.web}
      />
      {state !== 'ok' && (
        <View style={[StyleSheet.absoluteFill, styles.center]} pointerEvents="none">
          <ActivityIndicator color={colors.ink2} />
          <Text style={type.small}>Cargando mapa…</Text>
        </View>
      )}
    </View>
  );
}

const styles = StyleSheet.create({
  box: { height: 340, backgroundColor: colors.face },
  web: { flex: 1, backgroundColor: colors.face },
  center: { alignItems: 'center', justifyContent: 'center', gap: space.sm, padding: space.lg },
  text: { textAlign: 'center' },
});
