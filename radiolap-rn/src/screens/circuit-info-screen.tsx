import { useState } from 'react';
import { ActivityIndicator, Image, Pressable, StyleSheet, Text, View } from 'react-native';

import { type Circuit } from '../circuit-info/openf1';
import { useCircuit } from '../circuit-info/use-circuit';

export type CircuitInfoProps = {
  sessionKey?: number;
};

export default function CircuitInfoScreen({ sessionKey }: CircuitInfoProps) {
  return (
    <View style={styles.screen}>
      {typeof sessionKey === 'number' ? (
        <CircuitInfoContent sessionKey={sessionKey} />
      ) : (
        <View style={styles.centered}>
          <Text style={styles.message}>경기 정보를 받지 못했습니다</Text>
        </View>
      )}
    </View>
  );
}

function CircuitInfoContent({ sessionKey }: { sessionKey: number }) {
  const { state, retry } = useCircuit(sessionKey);

  switch (state.status) {
    case 'loading':
      return (
        <View style={styles.centered}>
          <ActivityIndicator />
          <Text style={styles.message}>서킷 정보를 불러오는 중입니다</Text>
        </View>
      );
    case 'failed':
      return (
        <View style={styles.centered}>
          <Text style={styles.message}>서킷 정보를 불러오지 못했습니다</Text>
          <Pressable onPress={retry} style={styles.button}>
            <Text style={styles.buttonLabel}>다시 시도</Text>
          </Pressable>
        </View>
      );
    case 'loaded':
      return <CircuitDetail circuit={state.circuit} />;
  }
}

function CircuitDetail({ circuit }: { circuit: Circuit }) {
  const place = [circuit.location, circuit.country].filter(Boolean).join(' · ');

  return (
    <View style={styles.detail}>
      {circuit.imageUrl && <CircuitImage url={circuit.imageUrl} />}
      <Text style={styles.name}>{circuit.name}</Text>
      {place !== '' && <Text style={styles.place}>{place}</Text>}
      {circuit.type && <InfoRow label="유형" value={circuit.type} />}
      {circuit.meetingName && <InfoRow label="대회" value={circuit.meetingName} />}
    </View>
  );
}

function CircuitImage({ url }: { url: string }) {
  const [failed, setFailed] = useState(false);

  if (failed) return null;

  return (
    <View style={styles.imageCard}>
      <Image
        source={{ uri: url }}
        style={styles.image}
        resizeMode="contain"
        onError={() => setFailed(true)}
      />
    </View>
  );
}

function InfoRow({ label, value }: { label: string; value: string }) {
  return (
    <View style={styles.row}>
      <Text style={styles.rowLabel}>{label}</Text>
      <Text style={styles.rowValue}>{value}</Text>
    </View>
  );
}

const styles = StyleSheet.create({
  screen: {
    flex: 1,
    backgroundColor: '#ffffff',
  },
  centered: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
    gap: 16,
    padding: 24,
  },
  message: {
    fontSize: 16,
    color: '#444444',
    textAlign: 'center',
  },
  button: {
    paddingHorizontal: 20,
    paddingVertical: 10,
    borderRadius: 10,
    backgroundColor: '#111111',
  },
  buttonLabel: {
    fontSize: 16,
    fontWeight: '600',
    color: '#ffffff',
  },
  detail: {
    flex: 1,
    paddingHorizontal: 24,
    paddingTop: 8,
  },
  imageCard: {
    borderRadius: 16,
    padding: 16,
    marginBottom: 24,
    backgroundColor: '#e8e8ed',
  },
  image: {
    width: '100%',
    aspectRatio: 4 / 3,
  },
  name: {
    fontSize: 28,
    fontWeight: '700',
    color: '#111111',
  },
  place: {
    fontSize: 16,
    color: '#666666',
    marginTop: 4,
    marginBottom: 24,
  },
  row: {
    paddingVertical: 12,
    borderTopWidth: StyleSheet.hairlineWidth,
    borderTopColor: '#cccccc',
  },
  rowLabel: {
    fontSize: 13,
    color: '#666666',
    marginBottom: 4,
  },
  rowValue: {
    fontSize: 16,
    color: '#111111',
  },
});
