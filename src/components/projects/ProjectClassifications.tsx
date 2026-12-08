import { Checkbox } from '@/components/ui/checkbox';
import { Label } from '@/components/ui/label';
import { PROJECT_CLASSIFICATIONS } from '@/lib/project-classifications';

export function ProjectClassificationPicker({ id, value, onChange, disabled = false }: {
  id: string; value: string[]; onChange: (value: string[]) => void; disabled?: boolean;
}) {
  return <fieldset className="grid gap-1.5" disabled={disabled}>
    <legend className="mb-1.5 text-sm font-medium">Classification</legend>
    <div className="grid gap-x-4 sm:grid-cols-2">
      {PROJECT_CLASSIFICATIONS.map(option => <Label key={option} htmlFor={`${id}-${option}`} className="flex min-h-11 cursor-pointer items-center gap-3">
        <Checkbox id={`${id}-${option}`} className="min-h-4" checked={value.includes(option)} disabled={disabled}
          onCheckedChange={checked => onChange(checked === true ? [...value, option] : value.filter(item => item !== option))} />
        {option}
      </Label>)}
    </div>
  </fieldset>;
}

export function ProjectClassificationLabels({ value }: { value: string[] | null }) {
  if (!value?.length) return null;
  return <div className="flex flex-wrap gap-1.5" aria-label="Project classifications">
    {value.map(option => <span key={option} className="rounded-full bg-secondary px-2.5 py-0.5 text-xs font-medium text-secondary-foreground">{option}</span>)}
  </div>;
}