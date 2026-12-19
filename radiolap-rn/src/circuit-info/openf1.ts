const BASE_URL = 'https://api.openf1.org/v1';

export type Circuit = {
  name: string;
  type: string | null;
  imageUrl: string | null;
  location: string | null;
  country: string | null;
  meetingName: string | null;
};

type SessionRecord = {
  meeting_key?: number | null;
};

type MeetingRecord = {
  circuit_short_name?: string | null;
  circuit_type?: string | null;
  circuit_image?: string | null;
  location?: string | null;
  country_name?: string | null;
  meeting_official_name?: string | null;
  meeting_name?: string | null;
};

export async function fetchCircuit(sessionKey: number, signal: AbortSignal): Promise<Circuit> {
  const session = await fetchFirst<SessionRecord>(`sessions?session_key=${sessionKey}`, signal);
  if (typeof session.meeting_key !== 'number') {
    throw new Error('OpenF1 session has no meeting_key');
  }
  const meeting = await fetchFirst<MeetingRecord>(`meetings?meeting_key=${session.meeting_key}`, signal);
  return toCircuit(meeting);
}

async function fetchFirst<Record>(path: string, signal: AbortSignal): Promise<Record> {
  const response = await fetch(`${BASE_URL}/${path}`, { signal });
  if (!response.ok) {
    throw new Error(`OpenF1 responded with ${response.status}`);
  }
  const records: Record[] = await response.json();
  const first = records[0];
  if (first === undefined) {
    throw new Error('OpenF1 returned no records');
  }
  return first;
}

function toCircuit(meeting: MeetingRecord): Circuit {
  if (typeof meeting.circuit_short_name !== 'string') {
    throw new Error('OpenF1 meeting has no circuit_short_name');
  }
  return {
    name: meeting.circuit_short_name,
    type: meeting.circuit_type ?? null,
    imageUrl: meeting.circuit_image?.replaceAll(' ', '%20') ?? null,
    location: meeting.location ?? null,
    country: meeting.country_name ?? null,
    meetingName: meeting.meeting_official_name ?? meeting.meeting_name ?? null,
  };
}
