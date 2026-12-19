import { createContext, useContext } from 'react'

import { translator, type Translate } from './texts'

/** The texts of the player's parts, set by `Player` for its language. */
export const TextsContext = createContext<Translate>(translator('es'))

export function useTexts(): Translate {
  return useContext(TextsContext)
}
