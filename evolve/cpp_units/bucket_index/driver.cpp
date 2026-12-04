int main(){
    int xs[] = {7, -7, 10, -10, -11, 0, 23, -23};
    for (int x : xs) printf("%d\n", bucket_index(x, 5));
    printf("%d\n", bucket_index(-7, -2));
    printf("%d\n", bucket_index(7, -2));
    return 0;
}
