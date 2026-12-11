
# Generic Metadata Value

Allowed values for metadata properties. Values may be a string, number, boolean, null, or an array of any of the above — but not a nested object; the server rejects metadata whose direct property values are JSON objects.

## Data Type

`String | nil | Integer | Float | TrueClass | FalseClass | Array[String | FalseClass]`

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

