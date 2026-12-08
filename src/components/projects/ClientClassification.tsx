import { Label } from '@/components/ui/label';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { CLIENT_CLASSIFICATIONS } from '@/lib/client-classification';

export function ClientClassificationSelect({ value, onChange, disabled = false, id }: {
  value: string; onChange: (value: string) => void; disabled?: boolean; id: string;
}) {
  return <div className="grid gap-1.5">
    <Label htmlFor={id}>Classification</Label>
    <Select value={value} onValueChange={onChange} disabled={disabled}>
      <SelectTrigger id={id} aria-label="Client classification" className="min-h-11"><SelectValue placeholder="Select classification" /></SelectTrigger>
      <SelectContent>{CLIENT_CLASSIFICATIONS.map(option => <SelectItem key={option} value={option}>{option}</SelectItem>)}</SelectContent>
    </Select>
  </div>;
}

export function ClientClassificationLabel({ value }: { value: string | null }) {
  if (!value) return null;
  return <span aria-label="Client classification" className="inline-block rounded-full bg-secondary px-2.5 py-0.5 text-xs font-medium text-secondary-foreground">{value}</span>;
}