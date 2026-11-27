import { Box, Button, Icon, Input, Stack } from '../../components';

/**
 * A search prompt line: icon, underlined input and a clear button.
 * Used by the fabricator UIs.
 */
export const SearchBar = (props) => {
  const { value, onInput, placeholder = 'Search...', ...rest } = props;
  return (
    <Box mb={1} px={0.5} {...rest}>
      <Stack align="center">
        <Stack.Item>
          <Icon name="search" color="label" />
        </Stack.Item>
        <Stack.Item grow>
          <Input
            fluid
            placeholder={placeholder}
            value={value}
            onInput={(e, newValue) => onInput(newValue)} />
        </Stack.Item>
        {!!value && (
          <Stack.Item>
            <Button icon="times" tooltip="Clear search" onClick={() => onInput('')} />
          </Stack.Item>
        )}
      </Stack>
    </Box>
  );
};
