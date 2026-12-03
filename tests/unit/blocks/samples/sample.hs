module Sample where

import Data.List
  ( nub
  , sort
  )

data Choice
  = Some Int
  | None

newtype Label = Label
  { text :: String
  }

class Score a where
  score :: a -> Int

instance Score Choice where
  score value =
    let bonus =
          if True
            then 1
            else 0
    in case value of
      Some n ->
        n + bonus
      None ->
        bonus

collect choices = do
  let values = [score item
               | item <- choices
               ]
  pure (map (\n ->
          n + 1) values)

answer =
  length
    (sort
       values
    )
  where
    values =
      nub [3, 1, 3]
