int bucket_index(int x, int width){
    int b = x / width;
    int r = x % width;
    return b * 10 + (r < 0 ? -r : r);
}
