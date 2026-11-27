import { useLocalState } from '../../backend';
import { Button } from '../../components';

/** Queues longer than this only show their first entries until expanded. */
export const QUEUE_FOLD_LIMIT = 10;

/**
 * Folds a long queue. Returns the entries to show and a toggle button
 * (null when the queue is short enough to show in full).
 * Entries keep their positions, so index-based actions still line up.
 */
export const useQueueFold = (context, key, items, limit = QUEUE_FOLD_LIMIT) => {
  const [expanded, setExpanded] = useLocalState(context, 'queue_fold_' + key, false);
  const hiddenCount = items.length - limit;
  if (hiddenCount <= 0) {
    return [items, null];
  }
  const toggle = (
    <Button
      mt={0.5}
      icon={expanded ? 'chevron-up' : 'chevron-down'}
      content={expanded ? 'Show fewer' : `Show all (${hiddenCount} more)`}
      onClick={() => setExpanded(!expanded)} />
  );
  return [expanded ? items : items.slice(0, limit), toggle];
};
