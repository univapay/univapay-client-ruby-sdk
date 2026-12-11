
# Transaction Token Metadata Additional Properties

Alias of GenericMetadataValue, retained because this schema name is part of the published SDK surface. Do not narrow it — see GenericMetadataValue for the contract.

## Data Type

`String | nil | Integer | Float | TrueClass | FalseClass | Array[String | nil | Integer | Float | TrueClass | FalseClass]`

## Cases

| Type |
|  --- |
| `String` |
| `Integer` |
| `Float` |
| `TrueClass \| FalseClass` |
| [`Array[Mixed]`](../../../doc/models/containers/generic-metadata-array-item.md) |

## String

### Initialization Code

#### Example

```ruby
value = 'sale'
```

## Integer

### Initialization Code

#### Example

```ruby
value = 10
```

## Float

### Initialization Code

#### Example

```ruby
value = 10.5
```

## TrueClass | FalseClass

### Initialization Code

#### Example

```ruby
value = true
```

## Array[Mixed]

### Initialization Code

#### Example

```ruby
value = [
  'sale',
  'promo'
]
```

