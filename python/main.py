#sum of two numbers, difference and product
a = int(input("Enter first number: "))
b = int(input("Enter second number: ")) 
print("Sum:", a + b)
print("Difference:", a - b)     
print("Product:", a * b)

#print even and odd inputs
num = int(input("Enter a number: "))
if num % 2 == 0:   
    print(num, "is even")
else:
    print(num, "is odd")

#input age minor or adult
age= int(input("Enter your age: "))
if age < 18:
    print("You are a minor.")    
else:
    print("You are an adult.")


#print the largest input
a = int(input("enter first  number: "))
b = int(input("enter second number: "))
if a>b:
    print(a, "is the greatest")
else:
    print(b, "is the greatest")