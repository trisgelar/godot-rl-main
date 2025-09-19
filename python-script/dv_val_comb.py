import math

num_points = int(input("Enter how many particles: "))
max_val = int(input("input val? : (default = -1): "))
min_x = 0
min_y = 0
max_x = 0
max_y = 0
if max_val == -1:
    max_x = 1000
    max_y = 1000
else:
    min_x = int(input("Min value x: "))
    min_y = int(input("Min value y: "))
    max_x = int(input("Max value x: "))
    max_y = int(input("Max value y: "))

# Generate combinations
combinations = []
for i in range(num_points + 1):
    total_min = abs(num_points - i) - 1
    config = []
    for j in range(num_points):
        if j > total_min:
            config.append((max_x, max_y))  # This point is at max
        else:
            config.append((min_x, min_y))  # The rest are at min
    combinations.append(config)


# Output the collected points
for idx, points in enumerate(combinations, start=1):
    sum_x = 0
    sum_y = 0
    for i, (x, y) in enumerate(points, start=1):
        sum_x += x
        sum_y += y
    mean_x = sum_x / num_points
    mean_y = sum_y / num_points
    sum_total = 0
    print("Points entered:")
    for i, (x, y) in enumerate(points, start=1):
        print(f"Point #{i}: x = {x}, y = {y}")
        sum_xy = (abs(x-mean_x))+(abs(y-mean_y))
        sum_total += math.sqrt(sum_xy)
    diversity_value = sum_total / num_points
    print(f'diversity value : {diversity_value}')

