import math
# Initialize an empty list to store points
points = []

# Step 1: Ask how many points
num_points = int(input("Enter how many particles: "))
sum_x = 0
sum_y = 0
# Step 2: Loop to input each point
for i in range(num_points):
    while True:
        try:
            # Input in format "x,y"
            coord = input(f"Enter coordinate #{i + 1} (format x,y): ")
            x_str, y_str = coord.strip().split(",")
            x, y = float(x_str), float(y_str)  # You can use int() if you only want integers
            sum_x += x
            sum_y += y
            points.append((x, y))
            break  # Exit the loop if successful
        except ValueError:
            print("Invalid input format. Please enter in 'x,y' format (e.g., 3,4).")

mean_x = sum_x / num_points
mean_y = sum_y / num_points
sum_total = 0
# Output the collected points
print("Points entered:")
for i, (x, y) in enumerate(points, start=1):
    #print(f"Point #{i}: x = {x}, y = {y}")
    sum_xy = (abs(x-mean_x))+(abs(y-mean_y))
    sum_total += math.sqrt(sum_xy)

diversity_value = sum_total / num_points

print(f'diversity value : {diversity_value}')
