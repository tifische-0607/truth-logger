import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { CLIENT_STATES } from '@/lib/client-state';

export function ClientStateSelect({ value, onChange, disabled = false, id }: {
  value: string; onChange: (value: string) => void; disabled?: boolean; id: string;
}) {
  return <div className="grid gap-1.5">
    <Label htmlFor={id}>State</Label>
    <Select value={value} onValueChange={onChange} disabled={disabled}>
      <SelectTrigger id={id} aria-label="Client state" className="min-h-11"><SelectValue placeholder="Select state" /></SelectTrigger>
      <SelectContent>{CLIENT_STATES.map(option => <SelectItem key={option} value={option}>{option}</SelectItem>)}</SelectContent>
    </Select>
  </div>;
}

export function ClientStateLabel({ value }: { value: string | null | undefined }) {
  if (!value) return null;
  return <span aria-label="Client state" className="inline-block rounded-full border px-2.5 py-0.5 text-xs font-medium">{value}</span>;
}
